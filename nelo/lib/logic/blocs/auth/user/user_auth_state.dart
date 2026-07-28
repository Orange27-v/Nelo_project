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

/// What the funnel is doing right now.
///
/// Every step is a network write, so a screen needs to know whether to show a
/// spinner, and whether the last attempt was refused.
enum UserAuthStatus { idle, submitting, failure }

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
    this.status = UserAuthStatus.idle,
    this.errorCode,
    this.errorMessage,
    this.fieldErrors = const {},
    this.maskedPhone = '',
    this.resendAvailableAt,
    this.attemptsLeft,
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
        status,
        errorCode,
        errorMessage,
        fieldErrors,
        maskedPhone,
        resendAvailableAt,
        attemptsLeft,
      ];

  /// Whether a step is in flight, and whether the last one was refused.
  final UserAuthStatus status;

  /// The server's stable code — `phone_already_registered`, `code_expired`,
  /// `challenge_locked`. Screens branch on this, never on the message.
  final String? errorCode;

  /// The server's own wording, written for a customer. Shown as-is.
  final String? errorMessage;

  /// Per-field validation, for marking the offending input.
  final Map<String, List<String>> fieldErrors;

  /// "+234 80•• ••• 4567" — masked by the server, for the OTP screen.
  final String maskedPhone;

  /// When another code may be asked for. Drives a visible countdown rather
  /// than a disabled button with no explanation.
  final DateTime? resendAvailableAt;

  /// How many wrong codes are left before the challenge locks.
  final int? attemptsLeft;

  bool get isSubmitting => status == UserAuthStatus.submitting;

  bool get hasError => status == UserAuthStatus.failure;

  /// Seconds until a resend is allowed, floored at zero.
  int resendCountdown([DateTime? now]) {
    final at = resendAvailableAt;
    if (at == null) return 0;

    final left = at.difference(now ?? DateTime.now()).inSeconds;

    return left > 0 ? left : 0;
  }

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
    UserAuthStatus? status,
    String? errorCode,
    String? errorMessage,
    Map<String, List<String>>? fieldErrors,
    String? maskedPhone,
    DateTime? resendAvailableAt,
    int? attemptsLeft,
    bool clearError = false,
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
      status: status ?? this.status,
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      fieldErrors: clearError ? const {} : (fieldErrors ?? this.fieldErrors),
      maskedPhone: maskedPhone ?? this.maskedPhone,
      resendAvailableAt: resendAvailableAt ?? this.resendAvailableAt,
      attemptsLeft: clearError ? null : (attemptsLeft ?? this.attemptsLeft),
    );
  }
}
