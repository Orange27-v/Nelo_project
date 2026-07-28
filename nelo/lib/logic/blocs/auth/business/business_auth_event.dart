import 'package:equatable/equatable.dart';

/// Events for the BUSINESS flow only. Customer events live in
/// user_auth_event.dart and are deliberately not interchangeable.
abstract class BusinessAuthEvent extends Equatable {
  const BusinessAuthEvent();

  @override
  List<Object?> get props => [];
}

/// "Sign in" on the business entry screen.
class BusinessLoginRequested extends BusinessAuthEvent {
  const BusinessLoginRequested();
}

/// "Register a business" on the business entry screen.
class BusinessRegistrationRequested extends BusinessAuthEvent {
  const BusinessRegistrationRequested();
}

class BusinessPhoneSubmitted extends BusinessAuthEvent {
  final String phone;
  const BusinessPhoneSubmitted(this.phone);

  @override
  List<Object?> get props => [phone];
}

class BusinessOtpVerified extends BusinessAuthEvent {
  final String code;

  const BusinessOtpVerified(this.code);

  @override
  List<Object?> get props => [code];
}

/// Back from the OTP screen — returns to phone entry, keeping the number.
class BusinessOtpDismissed extends BusinessAuthEvent {
  const BusinessOtpDismissed();
}

class BusinessProfileSubmitted extends BusinessAuthEvent {
  final String businessName;
  final String businessEmail;
  final String category;
  final String description;

  const BusinessProfileSubmitted({
    required this.businessName,
    required this.businessEmail,
    required this.category,
    required this.description,
  });

  @override
  List<Object?> get props =>
      [businessName, businessEmail, category, description];
}

/// Trading state chosen. Carries the dataset id for the LGA lookup.
class BusinessStateSubmitted extends BusinessAuthEvent {
  final String stateId;
  final String stateName;
  const BusinessStateSubmitted({
    required this.stateId,
    required this.stateName,
  });

  @override
  List<Object?> get props => [stateId, stateName];
}

/// Trading LGA chosen within the already-selected state.
class BusinessLgaSubmitted extends BusinessAuthEvent {
  final String lgaId;
  final String lga;
  const BusinessLgaSubmitted({required this.lgaId, required this.lga});

  @override
  List<Object?> get props => [lgaId, lga];
}

/// Back one step in the registration funnel, keeping collected data.
class BusinessStepBack extends BusinessAuthEvent {
  const BusinessStepBack();
}

/// Which customer categories this business wants to reach.
class BusinessAudienceSubmitted extends BusinessAuthEvent {
  final List<String> targetInterests;
  const BusinessAudienceSubmitted(this.targetInterests);

  @override
  List<Object?> get props => [targetInterests];
}

/// Merchant terms accepted — pricing and platform fee.
class BusinessTermsAccepted extends BusinessAuthEvent {
  const BusinessTermsAccepted();
}

class BusinessContactPermissionAnswered extends BusinessAuthEvent {
  final bool granted;
  const BusinessContactPermissionAnswered(this.granted);

  @override
  List<Object?> get props => [granted];
}

class BusinessNotificationPermissionAnswered extends BusinessAuthEvent {
  final bool granted;
  const BusinessNotificationPermissionAnswered(this.granted);

  @override
  List<Object?> get props => [granted];
}

/// Success screen dismissed — goes straight to the dashboard, no re-login.
class BusinessWelcomeDismissed extends BusinessAuthEvent {
  const BusinessWelcomeDismissed();
}

/// Abandon the business flow and clear everything collected.
class BusinessAuthReset extends BusinessAuthEvent {
  const BusinessAuthReset();
}

/// Ask for another code. Refused by the server until the cooldown elapses.
class BusinessOtpResendRequested extends BusinessAuthEvent {
  const BusinessOtpResendRequested();
}
