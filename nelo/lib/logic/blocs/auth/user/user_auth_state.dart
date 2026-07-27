import 'package:equatable/equatable.dart';

/// Steps in the CUSTOMER flow only.
///
/// The customer funnel is: who are you (phone) → where are you (location)
/// → what do you like (interests) → tell us about you (profile) → agree
/// → permissions → done.
enum UserAuthStage {
  /// Sign in or create account.
  entry,

  /// Returning customer: phone entry.
  loginPhone,

  /// Returning customer: OTP.
  loginOtp,

  /// New customer: phone entry.
  signupPhone,

  /// New customer: OTP.
  signupOtp,

  /// Pick a state.
  stateSelection,

  /// Pick an LGA within that state.
  lgaSelection,

  /// Categories the customer wants to hear from.
  interests,

  /// Name, gender, DOB, bio.
  profile,

  /// Earning terms + consent checkbox.
  terms,

  /// Contacts permission — required for the ₦25 payout mechanic.
  contactPermission,

  /// Notifications permission — optional.
  notificationPermission,

  /// Success screen.
  welcome,

  /// Terminal. The root router swaps to the customer dashboard.
  authenticated,
}

class UserAuthState extends Equatable {
  final UserAuthStage stage;

  // --- Collected in memory only. Nothing is persisted. ---
  final String phone;

  /// Dataset id of the chosen state — needed to look up its LGAs.
  final String stateId;
  final String stateName;
  final String lga;
  final String lgaId;
  final List<String> interests;
  final String fullName;
  final String gender;
  final String dob;
  final String bio;

  /// When the customer accepted the earning terms. Held in memory for the
  /// session; the backend will own this record once wired.
  final DateTime? consentAcceptedAt;

  /// False means the sync CTA must explain itself before running.
  final bool contactPermissionGranted;
  final bool notificationPermissionGranted;

  const UserAuthState({
    this.stage = UserAuthStage.entry,
    this.phone = '',
    this.stateId = '',
    this.stateName = '',
    this.lga = '',
    this.lgaId = '',
    this.interests = const [],
    this.fullName = '',
    this.gender = '',
    this.dob = '',
    this.bio = '',
    this.consentAcceptedAt,
    this.contactPermissionGranted = false,
    this.notificationPermissionGranted = false,
  });

  /// True while the customer is inside the signup funnel rather than login.
  bool get isSigningUp =>
      stage != UserAuthStage.entry &&
      stage != UserAuthStage.loginPhone &&
      stage != UserAuthStage.loginOtp;

  /// Progress through the signup funnel, for the step indicator.
  /// Login has no progress bar — it is two screens.
  int get signupStep {
    switch (stage) {
      case UserAuthStage.signupPhone:
        return 1;
      case UserAuthStage.signupOtp:
        return 2;
      case UserAuthStage.stateSelection:
        return 3;
      case UserAuthStage.lgaSelection:
        return 4;
      case UserAuthStage.interests:
        return 5;
      case UserAuthStage.profile:
        return 6;
      case UserAuthStage.terms:
        return 7;
      case UserAuthStage.contactPermission:
        return 8;
      case UserAuthStage.notificationPermission:
        return 9;
      default:
        return 0;
    }
  }

  static const int totalSignupSteps = 9;

  @override
  List<Object?> get props => [
        stage,
        phone,
        stateId,
        stateName,
        lga,
        lgaId,
        interests,
        fullName,
        gender,
        dob,
        bio,
        consentAcceptedAt,
        contactPermissionGranted,
        notificationPermissionGranted,
      ];

  UserAuthState copyWith({
    UserAuthStage? stage,
    String? phone,
    String? stateId,
    String? stateName,
    String? lga,
    String? lgaId,
    List<String>? interests,
    String? fullName,
    String? gender,
    String? dob,
    String? bio,
    DateTime? consentAcceptedAt,
    bool? contactPermissionGranted,
    bool? notificationPermissionGranted,
  }) {
    return UserAuthState(
      stage: stage ?? this.stage,
      phone: phone ?? this.phone,
      stateId: stateId ?? this.stateId,
      stateName: stateName ?? this.stateName,
      lga: lga ?? this.lga,
      lgaId: lgaId ?? this.lgaId,
      interests: interests ?? this.interests,
      fullName: fullName ?? this.fullName,
      gender: gender ?? this.gender,
      dob: dob ?? this.dob,
      bio: bio ?? this.bio,
      consentAcceptedAt: consentAcceptedAt ?? this.consentAcceptedAt,
      contactPermissionGranted:
          contactPermissionGranted ?? this.contactPermissionGranted,
      notificationPermissionGranted:
          notificationPermissionGranted ?? this.notificationPermissionGranted,
    );
  }
}
