import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_event.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_state.dart';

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
/// Nothing is persisted. State lives here for the lifetime of the app.
class BusinessAuthBloc extends Bloc<BusinessAuthEvent, BusinessAuthState> {
  BusinessAuthBloc() : super(const BusinessAuthState()) {
    on<BusinessLoginRequested>(_onLoginRequested);
    on<BusinessRegistrationRequested>(_onRegistrationRequested);
    on<BusinessPhoneSubmitted>(_onPhoneSubmitted);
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

  void _onLoginRequested(
      BusinessLoginRequested event, Emitter<BusinessAuthState> emit) {
    emit(state.copyWith(stage: BusinessAuthStage.loginPhone));
  }

  void _onRegistrationRequested(
      BusinessRegistrationRequested event, Emitter<BusinessAuthState> emit) {
    emit(state.copyWith(stage: BusinessAuthStage.signupPhone));
  }

  void _onPhoneSubmitted(
      BusinessPhoneSubmitted event, Emitter<BusinessAuthState> emit) {
    final next = state.stage == BusinessAuthStage.loginPhone
        ? BusinessAuthStage.loginOtp
        : BusinessAuthStage.signupOtp;

    emit(state.copyWith(phone: event.phone, stage: next));
  }

  void _onOtpVerified(
      BusinessOtpVerified event, Emitter<BusinessAuthState> emit) {
    if (state.stage == BusinessAuthStage.loginOtp) {
      emit(state.copyWith(stage: BusinessAuthStage.authenticated));
      return;
    }
    emit(state.copyWith(stage: BusinessAuthStage.businessProfile));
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

  void _onTermsAccepted(
      BusinessTermsAccepted event, Emitter<BusinessAuthState> emit) {
    emit(state.copyWith(
      termsAcceptedAt: DateTime.now(),
      stage: BusinessAuthStage.contactPermission,
    ));
  }

  void _onContactPermissionAnswered(
      BusinessContactPermissionAnswered event,
      Emitter<BusinessAuthState> emit) {
    emit(state.copyWith(
      contactPermissionGranted: event.granted,
      stage: BusinessAuthStage.notificationPermission,
    ));
  }

  void _onNotificationPermissionAnswered(
      BusinessNotificationPermissionAnswered event,
      Emitter<BusinessAuthState> emit) {
    emit(state.copyWith(
      notificationPermissionGranted: event.granted,
      stage: BusinessAuthStage.welcome,
    ));
  }

  /// The number was verified at the OTP step. Go straight to the dashboard.
  void _onWelcomeDismissed(
      BusinessWelcomeDismissed event, Emitter<BusinessAuthState> emit) {
    emit(state.copyWith(stage: BusinessAuthStage.authenticated));
  }

  void _onReset(BusinessAuthReset event, Emitter<BusinessAuthState> emit) {
    emit(const BusinessAuthState());
  }
}
