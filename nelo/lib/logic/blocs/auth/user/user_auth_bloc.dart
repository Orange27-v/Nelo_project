import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_event.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_state.dart';

/// CUSTOMER signup and login.
///
/// Identity is the WhatsApp number. There is no password and no email —
/// signup and login both prove ownership of the same number by OTP, so a
/// customer can always get back into the account they just created.
///
/// Login   : phone → OTP → dashboard                      (2 steps)
/// Signup  : phone → OTP → state → LGA → interests → profile
///           → terms → contacts → notifications → welcome  (9 steps)
///
/// Nothing is persisted. State lives here for the lifetime of the app.
class UserAuthBloc extends Bloc<UserAuthEvent, UserAuthState> {
  UserAuthBloc() : super(const UserAuthState()) {
    on<UserLoginRequested>(_onLoginRequested);
    on<UserSignupRequested>(_onSignupRequested);
    on<UserPhoneSubmitted>(_onPhoneSubmitted);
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
    on<UserWelcomeDismissed>(_onWelcomeDismissed);
    on<UserAuthReset>(_onReset);
  }

  void _onLoginRequested(UserLoginRequested event, Emitter<UserAuthState> emit) {
    emit(state.copyWith(stage: UserAuthStage.loginPhone));
  }

  void _onSignupRequested(
      UserSignupRequested event, Emitter<UserAuthState> emit) {
    emit(state.copyWith(stage: UserAuthStage.signupPhone));
  }

  void _onPhoneSubmitted(
      UserPhoneSubmitted event, Emitter<UserAuthState> emit) {
    // Stay on whichever branch we were already on.
    final next = state.stage == UserAuthStage.loginPhone
        ? UserAuthStage.loginOtp
        : UserAuthStage.signupOtp;

    emit(state.copyWith(phone: event.phone, stage: next));
  }

  void _onOtpVerified(UserOtpVerified event, Emitter<UserAuthState> emit) {
    // Login is done at this point. Signup continues into the funnel.
    if (state.stage == UserAuthStage.loginOtp) {
      emit(state.copyWith(stage: UserAuthStage.authenticated));
      return;
    }
    emit(state.copyWith(stage: UserAuthStage.stateSelection));
  }

  /// Back from OTP returns to phone entry with the number intact —
  /// it does not tear down the flow.
  void _onOtpDismissed(UserOtpDismissed event, Emitter<UserAuthState> emit) {
    final back = state.stage == UserAuthStage.loginOtp
        ? UserAuthStage.loginPhone
        : UserAuthStage.signupPhone;

    emit(state.copyWith(stage: back));
  }

  /// Changing state invalidates any LGA already picked underneath it.
  void _onStateSubmitted(
      UserStateSubmitted event, Emitter<UserAuthState> emit) {
    final stateChanged = event.stateId != state.stateId;

    emit(state.copyWith(
      stateId: event.stateId,
      stateName: event.stateName,
      lga: stateChanged ? '' : state.lga,
      lgaId: stateChanged ? '' : state.lgaId,
      stage: UserAuthStage.lgaSelection,
    ));
  }

  void _onLgaSubmitted(UserLgaSubmitted event, Emitter<UserAuthState> emit) {
    emit(state.copyWith(
      lgaId: event.lgaId,
      lga: event.lga,
      stage: UserAuthStage.interests,
    ));
  }

  /// One step back through the signup funnel. Nothing already collected is
  /// discarded, so the customer can correct an earlier answer and come
  /// forward again.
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
    if (target != null) emit(state.copyWith(stage: target));
  }

  void _onInterestsSubmitted(
      UserInterestsSubmitted event, Emitter<UserAuthState> emit) {
    emit(state.copyWith(
      interests: event.interests,
      stage: UserAuthStage.profile,
    ));
  }

  void _onProfileSubmitted(
      UserProfileSubmitted event, Emitter<UserAuthState> emit) {
    emit(state.copyWith(
      fullName: event.fullName,
      gender: event.gender,
      dob: event.dob,
      bio: event.bio,
      stage: UserAuthStage.terms,
    ));
  }

  void _onTermsAccepted(UserTermsAccepted event, Emitter<UserAuthState> emit) {
    emit(state.copyWith(
      consentAcceptedAt: DateTime.now(),
      stage: UserAuthStage.contactPermission,
    ));
  }

  /// A denial does not block signup — it is recorded so the sync CTA can
  /// explain itself later instead of failing mid-transaction.
  void _onContactPermissionAnswered(
      UserContactPermissionAnswered event, Emitter<UserAuthState> emit) {
    emit(state.copyWith(
      contactPermissionGranted: event.granted,
      stage: UserAuthStage.notificationPermission,
    ));
  }

  void _onNotificationPermissionAnswered(
      UserNotificationPermissionAnswered event, Emitter<UserAuthState> emit) {
    emit(state.copyWith(
      notificationPermissionGranted: event.granted,
      stage: UserAuthStage.welcome,
    ));
  }

  /// The number was verified at the OTP step, so the account is already
  /// proven. Go straight to the dashboard — no second OTP, no re-login.
  void _onWelcomeDismissed(
      UserWelcomeDismissed event, Emitter<UserAuthState> emit) {
    emit(state.copyWith(stage: UserAuthStage.authenticated));
  }

  void _onReset(UserAuthReset event, Emitter<UserAuthState> emit) {
    emit(const UserAuthState());
  }
}
