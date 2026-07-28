import 'package:equatable/equatable.dart';
import 'package:nelo/models/session.dart';

/// Events for the CUSTOMER flow only. Business events live in
/// business_auth_event.dart and are deliberately not interchangeable.
abstract class UserAuthEvent extends Equatable {
  const UserAuthEvent();

  @override
  List<Object?> get props => [];
}

/// "Sign in" on the customer entry screen.
class UserLoginRequested extends UserAuthEvent {
  const UserLoginRequested();
}

/// "Create account" on the customer entry screen.
class UserSignupRequested extends UserAuthEvent {
  const UserSignupRequested();
}

/// Phone submitted, on either the login or signup branch.
class UserPhoneSubmitted extends UserAuthEvent {
  final String phone;
  const UserPhoneSubmitted(this.phone);

  @override
  List<Object?> get props => [phone];
}

/// The code the customer typed. Verified against the server, which decides
/// whether it is right — the app never checks a code itself.
class UserOtpVerified extends UserAuthEvent {
  final String code;

  const UserOtpVerified(this.code);

  @override
  List<Object?> get props => [code];
}

/// Back from the OTP screen — returns to phone entry, keeping the number.
class UserOtpDismissed extends UserAuthEvent {
  const UserOtpDismissed();
}

/// State chosen. Carries the dataset id so the LGA screen can query it.
class UserStateSubmitted extends UserAuthEvent {
  final String stateId;
  final String stateName;
  const UserStateSubmitted({required this.stateId, required this.stateName});

  @override
  List<Object?> get props => [stateId, stateName];
}

/// LGA chosen within the already-selected state.
class UserLgaSubmitted extends UserAuthEvent {
  final String lgaId;
  final String lga;
  const UserLgaSubmitted({required this.lgaId, required this.lga});

  @override
  List<Object?> get props => [lgaId, lga];
}

/// Back one step in the signup funnel, keeping everything collected so far.
class UserStepBack extends UserAuthEvent {
  const UserStepBack();
}

class UserInterestsSubmitted extends UserAuthEvent {
  final List<String> interests;
  const UserInterestsSubmitted(this.interests);

  @override
  List<Object?> get props => [interests];
}

class UserProfileSubmitted extends UserAuthEvent {
  final String fullName;
  final String gender;
  final String dob;
  final String bio;

  const UserProfileSubmitted({
    required this.fullName,
    required this.gender,
    required this.dob,
    required this.bio,
  });

  @override
  List<Object?> get props => [fullName, gender, dob, bio];
}

/// Consent checkbox ticked and confirmed. Stamps the acceptance time.
class UserTermsAccepted extends UserAuthEvent {
  const UserTermsAccepted();
}

class UserContactPermissionAnswered extends UserAuthEvent {
  final bool granted;
  const UserContactPermissionAnswered(this.granted);

  @override
  List<Object?> get props => [granted];
}

class UserNotificationPermissionAnswered extends UserAuthEvent {
  final bool granted;
  const UserNotificationPermissionAnswered(this.granted);

  @override
  List<Object?> get props => [granted];
}

/// Success screen dismissed — goes straight to the dashboard, no re-login.
class UserWelcomeDismissed extends UserAuthEvent {
  const UserWelcomeDismissed();
}

/// Abandon the customer flow and clear everything collected.
class UserAuthReset extends UserAuthEvent {
  const UserAuthReset();
}

/// Ask for another code. Refused by the server until the cooldown elapses.
class UserOtpResendRequested extends UserAuthEvent {
  const UserOtpResendRequested();
}

/// A restored session dropped the customer back into an unfinished funnel.
/// Carries the step the SERVER says is missing.
class UserFunnelResumed extends UserAuthEvent {
  final Session session;

  const UserFunnelResumed(this.session);

  @override
  List<Object?> get props => [session];
}
