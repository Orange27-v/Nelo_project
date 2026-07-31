import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/friendly_error.dart';
import 'package:nelo/data/repositories/onboarding_repository.dart';
import 'package:nelo/data/repositories/session_repository.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_event.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_state.dart';
import 'package:nelo/models/session.dart';

/// BUSINESS registration and login.
///
/// Same identity model as the customer side — the WhatsApp number, verified
/// by OTP, with no password — but a different funnel, because a merchant is
/// registering an organisation rather than a person.
///
/// Login    : phone → OTP → dashboard                        (2 steps)
/// Register : phone → OTP → business profile → trading state
///            → trading LGA → target audience → merchant terms
///            → contacts → notifications → welcome            (9 steps)
///
/// The shape differs from the customer funnel in one important way. A customer
/// writes each step as they go, because the account exists the moment the
/// number is verified. A merchant's *profile* does not exist until it is
/// created, and the server creates it in one call — so the middle of this
/// funnel is collected locally and posted at the terms step, which is also
/// where the merchant agrees to pay per sync. Nothing is charged before that,
/// and abandoning halfway leaves a customer account with no business attached
/// rather than a half-built merchant.
class BusinessAuthBloc extends Bloc<BusinessAuthEvent, BusinessAuthState> {
  BusinessAuthBloc({
    required SessionRepository sessions,
    required OnboardingRepository onboarding,
  })  : _sessions = sessions,
        _onboarding = onboarding,
        super(const BusinessAuthState()) {
    on<BusinessLoginRequested>(_onLoginRequested);
    on<BusinessRegistrationRequested>(_onRegistrationRequested);
    on<BusinessPhoneSubmitted>(_onPhoneSubmitted);
    on<BusinessOtpResendRequested>(_onResendRequested);
    on<BusinessOtpVerified>(_onOtpVerified);
    on<BusinessOtpDismissed>(_onOtpDismissed);
    on<BusinessProfileSubmitted>(_onProfileSubmitted);
    on<BusinessStateSubmitted>(_onStateSubmitted);
    on<BusinessLgaSubmitted>(_onLgaSubmitted);
    on<BusinessStepBack>(_onStepBack);
    on<BusinessAudienceSubmitted>(_onAudienceSubmitted);
    on<BusinessTermsAccepted>(_onTermsAccepted);
    on<BusinessContactPermissionAnswered>(_onContactPermissionAnswered);
    on<BusinessNotificationPermissionAnswered>(
        _onNotificationPermissionAnswered);
    on<BusinessWelcomeDismissed>(_onWelcomeDismissed);
    on<BusinessAuthReset>(_onReset);
  }

  final SessionRepository _sessions;
  final OnboardingRepository _onboarding;

  Session? get session => _sessions.current;

  void _onLoginRequested(
      BusinessLoginRequested event, Emitter<BusinessAuthState> emit) {
    emit(state.copyWith(stage: BusinessAuthStage.loginPhone));
  }

  void _onRegistrationRequested(
      BusinessRegistrationRequested event, Emitter<BusinessAuthState> emit) {
    emit(state.copyWith(stage: BusinessAuthStage.signupPhone));
  }

  Future<void> _onPhoneSubmitted(
    BusinessPhoneSubmitted event,
    Emitter<BusinessAuthState> emit,
  ) async {
    final isSignup = state.stage != BusinessAuthStage.loginPhone;

    emit(state.copyWith(
      phone: event.phone,
      status: BusinessAuthStatus.submitting,
      clearError: true,
    ));

    try {
      final challenge = await _sessions.requestOtp(
        phone: event.phone,
        isSignup: isSignup,
      );

      emit(state.copyWith(
        status: BusinessAuthStatus.idle,
        maskedPhone: challenge.sentTo,
        resendAvailableAt: DateTime.now().add(challenge.resendIn),
        stage:
            isSignup ? BusinessAuthStage.signupOtp : BusinessAuthStage.loginOtp,
      ));
    } on ApiException catch (e) {
      emit(_failed(e));
    }
  }

  Future<void> _onResendRequested(
    BusinessOtpResendRequested event,
    Emitter<BusinessAuthState> emit,
  ) async {
    if (state.resendCountdown() > 0) return;

    emit(state.copyWith(
      status: BusinessAuthStatus.submitting,
      clearError: true,
    ));

    try {
      final challenge = await _sessions.requestOtp(
        phone: state.phone,
        isSignup: state.stage == BusinessAuthStage.signupOtp,
      );

      emit(state.copyWith(
        status: BusinessAuthStatus.idle,
        maskedPhone: challenge.sentTo,
        resendAvailableAt: DateTime.now().add(challenge.resendIn),
      ));
    } on RateLimitedException catch (e) {
      emit(_failed(e).copyWith(
        resendAvailableAt: DateTime.now().add(
          e.retryAfter ?? const Duration(seconds: 60),
        ),
      ));
    } on ApiException catch (e) {
      emit(_failed(e));
    }
  }

  Future<void> _onOtpVerified(
    BusinessOtpVerified event,
    Emitter<BusinessAuthState> emit,
  ) async {
    emit(state.copyWith(
      status: BusinessAuthStatus.submitting,
      clearError: true,
    ));

    try {
      final session = await _sessions.verifyOtp(
        phone: state.phone,
        code: event.code,
        // Ask for a business token. The server downgrades to a customer one
        // when there is no business profile yet, which is how registration
        // continues into the funnel below.
        profile: SessionProfile.business,
      );

      emit(state.copyWith(
        status: BusinessAuthStatus.idle,
        // A merchant who already has a profile is done; one who does not has a
        // funnel to walk, whichever button they pressed.
        stage: session.business != null
            ? BusinessAuthStage.authenticated
            : BusinessAuthStage.businessProfile,
      ));
    } on ApiException catch (e) {
      emit(_failed(e));
    }
  }

  void _onOtpDismissed(
      BusinessOtpDismissed event, Emitter<BusinessAuthState> emit) {
    final back = state.stage == BusinessAuthStage.loginOtp
        ? BusinessAuthStage.loginPhone
        : BusinessAuthStage.signupPhone;

    emit(state.copyWith(stage: back));
  }

  void _onProfileSubmitted(
      BusinessProfileSubmitted event, Emitter<BusinessAuthState> emit) {
    emit(state.copyWith(
      businessName: event.businessName,
      businessEmail: event.businessEmail,
      category: event.category,
      description: event.description,
      stage: BusinessAuthStage.tradingState,
    ));
  }

  /// Changing state invalidates any LGA already picked underneath it.
  void _onStateSubmitted(
      BusinessStateSubmitted event, Emitter<BusinessAuthState> emit) {
    final stateChanged = event.stateId != state.stateId;

    emit(state.copyWith(
      stateId: event.stateId,
      stateName: event.stateName,
      lga: stateChanged ? '' : state.lga,
      lgaId: stateChanged ? '' : state.lgaId,
      stage: BusinessAuthStage.tradingLga,
    ));
  }

  void _onLgaSubmitted(
      BusinessLgaSubmitted event, Emitter<BusinessAuthState> emit) {
    emit(state.copyWith(
      lgaId: event.lgaId,
      lga: event.lga,
      stage: BusinessAuthStage.targetAudience,
    ));
  }

  /// One step back through the registration funnel, keeping collected data.
  void _onStepBack(BusinessStepBack event, Emitter<BusinessAuthState> emit) {
    const previous = <BusinessAuthStage, BusinessAuthStage>{
      BusinessAuthStage.tradingState: BusinessAuthStage.businessProfile,
      BusinessAuthStage.tradingLga: BusinessAuthStage.tradingState,
      BusinessAuthStage.targetAudience: BusinessAuthStage.tradingLga,
      BusinessAuthStage.terms: BusinessAuthStage.targetAudience,
      BusinessAuthStage.contactPermission: BusinessAuthStage.terms,
      BusinessAuthStage.notificationPermission:
          BusinessAuthStage.contactPermission,
    };

    final target = previous[state.stage];
    if (target != null) emit(state.copyWith(stage: target));
  }

  void _onAudienceSubmitted(
      BusinessAudienceSubmitted event, Emitter<BusinessAuthState> emit) {
    emit(state.copyWith(
      targetInterests: event.targetInterests,
      stage: BusinessAuthStage.terms,
    ));
  }

  /// Agreeing to the merchant terms is what creates the business.
  ///
  /// One call, because that is the shape of the server's endpoint and because
  /// it is the honest moment: the terms being agreed to are the ₦36 per-sync
  /// terms, so the profile that will be charged should not exist before they
  /// are accepted.
  Future<void> _onTermsAccepted(
    BusinessTermsAccepted event,
    Emitter<BusinessAuthState> emit,
  ) async {
    emit(state.copyWith(
      termsAcceptedAt: DateTime.now(),
      status: BusinessAuthStatus.submitting,
      clearError: true,
    ));

    try {
      await _sessions.createBusinessProfile({
        'name': state.businessName,
        'category': state.category,
        'state': state.stateName,
        'lga': state.lga,
        if (state.businessEmail.isNotEmpty) 'email': state.businessEmail,
        if (state.description.isNotEmpty) 'description': state.description,
        'audience': state.targetInterests,
      });

      emit(state.copyWith(
        status: BusinessAuthStatus.idle,
        stage: BusinessAuthStage.contactPermission,
      ));
    } on ConflictException catch (e) {
      // The account already has a business — a second registration attempt,
      // or a funnel resumed after the create already landed. Carry on rather
      // than stranding them on the terms screen.
      emit(e.code == 'business_profile_exists'
          ? state.copyWith(
              status: BusinessAuthStatus.idle,
              stage: BusinessAuthStage.contactPermission,
            )
          : _failed(e));
    } on ApiException catch (e) {
      emit(_failed(e));
    }
  }

  Future<void> _writePermissions({
    required Emitter<BusinessAuthState> emit,
    bool? contacts,
    bool? notifications,
    required BusinessAuthStage next,
  }) async {
    try {
      await _onboarding.setPermissions(
        contacts: contacts,
        notifications: notifications,
      );
    } on ApiException catch (e) {
      // Recording the answer is best-effort: a merchant must not be stuck on
      // a permission screen because the network blinked, and the server asks
      // again on the next session anyway.
      return emit(_failed(e).copyWith(stage: next));
    }

    emit(state.copyWith(status: BusinessAuthStatus.idle, stage: next));
  }

  /// A merchant needs the contacts permission too — they save the customer's
  /// number when a sync completes, just as the customer saves theirs.
  Future<void> _onContactPermissionAnswered(
    BusinessContactPermissionAnswered event,
    Emitter<BusinessAuthState> emit,
  ) async {
    emit(state.copyWith(
      contactPermissionGranted: event.granted,
      status: BusinessAuthStatus.submitting,
      clearError: true,
    ));

    await _writePermissions(
      emit: emit,
      contacts: event.granted,
      next: BusinessAuthStage.notificationPermission,
    );
  }

  Future<void> _onNotificationPermissionAnswered(
    BusinessNotificationPermissionAnswered event,
    Emitter<BusinessAuthState> emit,
  ) async {
    emit(state.copyWith(
      notificationPermissionGranted: event.granted,
      status: BusinessAuthStatus.submitting,
      clearError: true,
    ));

    await _writePermissions(
      emit: emit,
      notifications: event.granted,
      next: BusinessAuthStage.welcome,
    );
  }

  /// The number was verified at the OTP step. Go straight to the dashboard.
  void _onWelcomeDismissed(
      BusinessWelcomeDismissed event, Emitter<BusinessAuthState> emit) {
    emit(state.copyWith(stage: BusinessAuthStage.authenticated));
  }

  void _onReset(BusinessAuthReset event, Emitter<BusinessAuthState> emit) {
    emit(const BusinessAuthState());
  }

  BusinessAuthState _failed(ApiException e) => state.copyWith(
        status: BusinessAuthStatus.failure,
        errorCode: e.code,
        // The screen shows this verbatim, so it is written for a person
        // rather than passed through from the wire.
        errorMessage: friendlyError(e),
        fieldErrors: e is ValidationException ? e.errors : const {},
      );
}
