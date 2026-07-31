import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/friendly_error.dart';
import 'package:nelo/data/repositories/onboarding_repository.dart';
import 'package:nelo/data/repositories/session_repository.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_event.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_state.dart';
import 'package:nelo/models/session.dart';

/// CUSTOMER signup and login.
///
/// Identity is the WhatsApp number. There is no password and no email —
/// signup and login both prove ownership of the same number by OTP, so a
/// customer can always get back into the account they just created.
///
/// Every step is a write, and the server answers with what is still missing.
/// That answer is what moves the funnel: this bloc does not decide a step is
/// finished, it renders whichever step the server says is next. An abandoned
/// signup therefore resumes in the same place on a different device, and the
/// app cannot walk somebody onto a dashboard the server does not consider
/// ready.
class UserAuthBloc extends Bloc<UserAuthEvent, UserAuthState> {
  UserAuthBloc({
    required SessionRepository sessions,
    required OnboardingRepository onboarding,
  })  : _sessions = sessions,
        _onboarding = onboarding,
        super(const UserAuthState()) {
    on<UserLoginRequested>(_onLoginRequested);
    on<UserSignupRequested>(_onSignupRequested);
    on<UserPhoneSubmitted>(_onPhoneSubmitted);
    on<UserOtpResendRequested>(_onResendRequested);
    on<UserOtpVerified>(_onOtpVerified);
    on<UserOtpDismissed>(_onOtpDismissed);
    on<UserStateSubmitted>(_onStateSubmitted);
    on<UserLgaSubmitted>(_onLgaSubmitted);
    on<UserStepBack>(_onStepBack);
    on<UserInterestsSubmitted>(_onInterestsSubmitted);
    on<UserProfileSubmitted>(_onProfileSubmitted);
    on<UserTermsAccepted>(_onTermsAccepted);
    on<UserContactPermissionAnswered>(_onContactPermissionAnswered);
    on<UserNotificationPermissionAnswered>(_onNotificationPermissionAnswered);
    on<UserFunnelResumed>(_onFunnelResumed);
    on<UserWelcomeDismissed>(_onWelcomeDismissed);
    on<UserAuthReset>(_onReset);
  }

  final SessionRepository _sessions;
  final OnboardingRepository _onboarding;

  /// The session as the last write left it, for the router to re-derive from.
  Session? get session => _sessions.current;

  void _onLoginRequested(UserLoginRequested event, Emitter<UserAuthState> emit) {
    emit(state.copyWith(stage: UserAuthStage.loginPhone, clearError: true));
  }

  void _onSignupRequested(
    UserSignupRequested event,
    Emitter<UserAuthState> emit,
  ) {
    emit(state.copyWith(stage: UserAuthStage.signupPhone, clearError: true));
  }

  /// Send a code.
  ///
  /// The purpose matters: the server refuses `signup` for a number it already
  /// knows and `login` for one it does not, rather than quietly creating a
  /// second account for somebody who tapped the wrong button.
  Future<void> _onPhoneSubmitted(
    UserPhoneSubmitted event,
    Emitter<UserAuthState> emit,
  ) async {
    final isSignup = state.stage != UserAuthStage.loginPhone;

    emit(state.copyWith(
      phone: event.phone,
      status: UserAuthStatus.submitting,
      clearError: true,
    ));

    try {
      final challenge = await _sessions.requestOtp(
        phone: event.phone,
        isSignup: isSignup,
      );

      emit(state.copyWith(
        status: UserAuthStatus.idle,
        maskedPhone: challenge.sentTo,
        resendAvailableAt: DateTime.now().add(challenge.resendIn),
        stage: isSignup ? UserAuthStage.signupOtp : UserAuthStage.loginOtp,
      ));
    } on ApiException catch (e) {
      // `phone_already_registered` and `phone_not_registered` are less errors
      // than the customer being on the wrong branch. The screen reads the code
      // and offers the other one with the number already filled in.
      emit(_failed(e));
    }
  }

  Future<void> _onResendRequested(
    UserOtpResendRequested event,
    Emitter<UserAuthState> emit,
  ) async {
    if (state.resendCountdown() > 0) return;

    emit(state.copyWith(status: UserAuthStatus.submitting, clearError: true));

    try {
      final challenge = await _sessions.requestOtp(
        phone: state.phone,
        isSignup: state.stage == UserAuthStage.signupOtp,
      );

      emit(state.copyWith(
        status: UserAuthStatus.idle,
        maskedPhone: challenge.sentTo,
        resendAvailableAt: DateTime.now().add(challenge.resendIn),
      ));
    } on RateLimitedException catch (e) {
      // The server owns the cooldown, so its answer replaces whatever the
      // client thought was left.
      emit(_failed(e).copyWith(
        resendAvailableAt: DateTime.now().add(
          e.retryAfter ?? const Duration(seconds: 60),
        ),
      ));
    } on ApiException catch (e) {
      emit(_failed(e));
    }
  }

  /// Verify the code and take the session.
  ///
  /// Where this lands is the server's call: a returning customer is finished
  /// and goes to the dashboard, a new one has a funnel to walk. Both come out
  /// of `next_step`.
  Future<void> _onOtpVerified(
    UserOtpVerified event,
    Emitter<UserAuthState> emit,
  ) async {
    emit(state.copyWith(status: UserAuthStatus.submitting, clearError: true));

    try {
      final session = await _sessions.verifyOtp(
        phone: state.phone,
        code: event.code,
      );

      emit(_fromSession(session));
    } on ApiException catch (e) {
      emit(_failed(e));
    }
  }

  /// Back from OTP returns to phone entry with the number intact — it does not
  /// tear down the flow, and it does not waste the code already sent.
  void _onOtpDismissed(UserOtpDismissed event, Emitter<UserAuthState> emit) {
    emit(state.copyWith(
      stage: state.stage == UserAuthStage.loginOtp
          ? UserAuthStage.loginPhone
          : UserAuthStage.signupPhone,
      clearError: true,
    ));
  }

  /// The state picker is local: the LGA list is derived from it, so nothing is
  /// written until both halves of the location are chosen.
  void _onStateSubmitted(
    UserStateSubmitted event,
    Emitter<UserAuthState> emit,
  ) {
    final changed = event.stateId != state.stateId;

    emit(state.copyWith(
      stateId: event.stateId,
      stateName: event.stateName,
      lga: changed ? '' : state.lga,
      lgaId: changed ? '' : state.lgaId,
      stage: UserAuthStage.lgaSelection,
      clearError: true,
    ));
  }

  Future<void> _onLgaSubmitted(
    UserLgaSubmitted event,
    Emitter<UserAuthState> emit,
  ) async {
    emit(state.copyWith(
      lgaId: event.lgaId,
      lga: event.lga,
      status: UserAuthStatus.submitting,
      clearError: true,
    ));

    await _write(
      emit,
      () => _onboarding.setLocation(state: state.stateName, lga: event.lga),
    );
  }

  /// One step back through the funnel.
  ///
  /// Purely local: nothing already written is undone, so correcting an earlier
  /// answer and coming forward again simply writes over it.
  void _onStepBack(UserStepBack event, Emitter<UserAuthState> emit) {
    const previous = <UserAuthStage, UserAuthStage>{
      UserAuthStage.lgaSelection: UserAuthStage.stateSelection,
      UserAuthStage.interests: UserAuthStage.lgaSelection,
      UserAuthStage.profile: UserAuthStage.interests,
      UserAuthStage.terms: UserAuthStage.profile,
      UserAuthStage.contactPermission: UserAuthStage.terms,
      UserAuthStage.notificationPermission: UserAuthStage.contactPermission,
    };

    final target = previous[state.stage];

    if (target != null) {
      emit(state.copyWith(stage: target, clearError: true));
    }
  }

  Future<void> _onInterestsSubmitted(
    UserInterestsSubmitted event,
    Emitter<UserAuthState> emit,
  ) async {
    emit(state.copyWith(
      interests: event.interests,
      status: UserAuthStatus.submitting,
      clearError: true,
    ));

    // Slugs, not names: the display name is not the key, and two categories
    // can read alike.
    await _write(emit, () => _onboarding.setInterests(event.interests));
  }

  Future<void> _onProfileSubmitted(
    UserProfileSubmitted event,
    Emitter<UserAuthState> emit,
  ) async {
    emit(state.copyWith(
      fullName: event.fullName,
      gender: event.gender,
      dob: event.dob,
      bio: event.bio,
      status: UserAuthStatus.submitting,
      clearError: true,
    ));

    await _write(
      emit,
      () => _onboarding.setProfile(
        name: event.fullName,
        gender: event.gender,
        dateOfBirth: DateTime.tryParse(event.dob),
        bio: event.bio,
      ),
    );
  }

  Future<void> _onTermsAccepted(
    UserTermsAccepted event,
    Emitter<UserAuthState> emit,
  ) async {
    emit(state.copyWith(
      status: UserAuthStatus.submitting,
      consentAcceptedAt: DateTime.now(),
      clearError: true,
    ));

    // The version is stamped by the server, never sent by the app.
    await _write(emit, _onboarding.acceptTerms);
  }

  /// A denial does not block signup.
  ///
  /// It is recorded, and the server then holds the account out of every lead
  /// search — a merchant must never pay to reach somebody whose device cannot
  /// complete a sync. The sync screen explains itself later rather than
  /// failing mid-transaction.
  Future<void> _onContactPermissionAnswered(
    UserContactPermissionAnswered event,
    Emitter<UserAuthState> emit,
  ) async {
    emit(state.copyWith(
      contactPermissionGranted: event.granted,
      status: UserAuthStatus.submitting,
      clearError: true,
    ));

    await _write(
      emit,
      () => _onboarding.setPermissions(contacts: event.granted),
      // The server considers the funnel done at this point, but there is one
      // more question to ask before the dashboard.
      onDone: (_) => emit(state.copyWith(
        stage: UserAuthStage.notificationPermission,
        status: UserAuthStatus.idle,
      )),
    );
  }

  Future<void> _onNotificationPermissionAnswered(
    UserNotificationPermissionAnswered event,
    Emitter<UserAuthState> emit,
  ) async {
    emit(state.copyWith(
      notificationPermissionGranted: event.granted,
      status: UserAuthStatus.submitting,
      clearError: true,
    ));

    await _write(
      emit,
      () => _onboarding.setPermissions(notifications: event.granted),
      // Land on the welcome screen rather than snapping to the dashboard: it
      // is the one moment to say what happens next, and it costs nothing
      // because the account is already usable.
      onDone: (_) => emit(state.copyWith(
        stage: UserAuthStage.welcome,
        status: UserAuthStatus.idle,
      )),
    );
  }

  /// A restored session dropped somebody back into an unfinished funnel.
  void _onFunnelResumed(UserFunnelResumed event, Emitter<UserAuthState> emit) {
    emit(_fromSession(event.session));
  }

  void _onWelcomeDismissed(
    UserWelcomeDismissed event,
    Emitter<UserAuthState> emit,
  ) {
    emit(state.copyWith(stage: UserAuthStage.authenticated));
  }

  void _onReset(UserAuthReset event, Emitter<UserAuthState> emit) {
    emit(const UserAuthState());
  }

  /// Runs a funnel write and routes on whatever the server says is next.
  Future<void> _write(
    Emitter<UserAuthState> emit,
    Future<Session> Function() write, {
    void Function(Session session)? onDone,
  }) async {
    try {
      final session = await write();
      _sessions.remember(session);

      if (onDone != null) return onDone(session);

      emit(_fromSession(session));
    } on ApiException catch (e) {
      emit(_failed(e));
    }
  }

  /// Turns the server's `next_step` into the screen that collects it.
  ///
  /// The two location screens collapse into one server step, so an account
  /// with a state already recorded resumes on the LGA picker rather than
  /// making somebody choose their state twice.
  UserAuthState _fromSession(Session session) {
    final user = session.user;

    final stage = switch (session.nextStep) {
      OnboardingStep.location => (user.state?.isNotEmpty ?? false)
          ? UserAuthStage.lgaSelection
          : UserAuthStage.stateSelection,
      OnboardingStep.interests => UserAuthStage.interests,
      OnboardingStep.profile => UserAuthStage.profile,
      OnboardingStep.terms => UserAuthStage.terms,
      OnboardingStep.contactPermission => UserAuthStage.contactPermission,
      OnboardingStep.done => UserAuthStage.authenticated,
    };

    return state.copyWith(
      stage: stage,
      status: UserAuthStatus.idle,
      clearError: true,
      phone: user.phone,
      stateName: user.state ?? state.stateName,
      lga: user.lga ?? state.lga,
      interests: user.interests.isEmpty ? state.interests : user.interests,
      fullName: user.name ?? state.fullName,
      contactPermissionGranted: user.contactPermission,
      notificationPermissionGranted: user.notificationPermission,
    );
  }

  UserAuthState _failed(ApiException e) => state.copyWith(
        status: UserAuthStatus.failure,
        errorCode: e.code,
        // The screen shows this verbatim, so it is written for a person
        // rather than passed through from the wire.
        errorMessage: friendlyError(e),
        fieldErrors: e is ValidationException ? e.errors : const {},
      );
}
