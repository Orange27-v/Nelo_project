import 'package:equatable/equatable.dart';

/// Steps in the BUSINESS flow only.
///
/// Deliberately not a mirror of the customer funnel. A business registers
/// an organisation, declares where it trades, and picks the audience it
/// wants to reach — the customer funnel asks none of those things.
enum BusinessAuthStage {
  /// Sign in or register a business.
  entry,

  /// Returning merchant: phone entry.
  loginPhone,

  /// Returning merchant: OTP.
  loginOtp,

  /// New merchant: phone entry.
  signupPhone,

  /// New merchant: OTP.
  signupOtp,

  /// Business name, category, email, description.
  businessProfile,

  /// State the business trades in.
  tradingState,

  /// LGA within that state.
  tradingLga,

  /// Customer categories this business wants to reach.
  targetAudience,

  /// Merchant terms — pricing and the platform fee.
  terms,

  /// Contacts permission.
  contactPermission,

  /// Notifications permission.
  notificationPermission,

  /// Success screen.
  welcome,

  /// Terminal. The root router swaps to the business dashboard.
  authenticated,
}

/// What the funnel is doing right now.
enum BusinessAuthStatus { idle, submitting, failure }

class BusinessAuthState extends Equatable {
  final BusinessAuthStage stage;

  // --- Collected in memory only. Nothing is persisted. ---
  final String phone;
  final String businessName;
  final String businessEmail;
  final String category;
  final String description;

  /// Dataset id of the chosen state — needed to look up its LGAs.
  final String stateId;
  final String stateName;
  final String lga;
  final String lgaId;

  /// Customer interest categories this business wants to sync with.
  final List<String> targetInterests;

  final DateTime? termsAcceptedAt;
  final bool contactPermissionGranted;
  final bool notificationPermissionGranted;

  const BusinessAuthState({
    this.stage = BusinessAuthStage.entry,
    this.phone = '',
    this.businessName = '',
    this.businessEmail = '',
    this.category = '',
    this.description = '',
    this.stateId = '',
    this.stateName = '',
    this.lga = '',
    this.lgaId = '',
    this.targetInterests = const [],
    this.termsAcceptedAt,
    this.contactPermissionGranted = false,
    this.notificationPermissionGranted = false,
    this.status = BusinessAuthStatus.idle,
    this.errorCode,
    this.errorMessage,
    this.fieldErrors = const {},
    this.maskedPhone = '',
    this.resendAvailableAt,
  });

  /// True while inside the registration funnel rather than login.
  bool get isRegistering =>
      stage != BusinessAuthStage.entry &&
      stage != BusinessAuthStage.loginPhone &&
      stage != BusinessAuthStage.loginOtp;

  /// Progress through the registration funnel, for the step indicator.
  int get registrationStep {
    switch (stage) {
      case BusinessAuthStage.signupPhone:
        return 1;
      case BusinessAuthStage.signupOtp:
        return 2;
      case BusinessAuthStage.businessProfile:
        return 3;
      case BusinessAuthStage.tradingState:
        return 4;
      case BusinessAuthStage.tradingLga:
        return 5;
      case BusinessAuthStage.targetAudience:
        return 6;
      case BusinessAuthStage.terms:
        return 7;
      case BusinessAuthStage.contactPermission:
        return 8;
      case BusinessAuthStage.notificationPermission:
        return 9;
      default:
        return 0;
    }
  }

  static const int totalRegistrationSteps = 9;

  @override
  List<Object?> get props => [
        stage,
        phone,
        businessName,
        businessEmail,
        category,
        description,
        stateId,
        stateName,
        lga,
        lgaId,
        targetInterests,
        termsAcceptedAt,
        contactPermissionGranted,
        notificationPermissionGranted,
        status,
        errorCode,
        errorMessage,
        fieldErrors,
        maskedPhone,
        resendAvailableAt,
      ];

  /// Whether a step is in flight, and whether the last one was refused.
  final BusinessAuthStatus status;

  /// The server's stable code. Screens branch on this, never on the message.
  final String? errorCode;

  /// The server's own wording, written for a merchant. Shown as-is.
  final String? errorMessage;

  final Map<String, List<String>> fieldErrors;

  /// Masked by the server, for the OTP screen.
  final String maskedPhone;

  final DateTime? resendAvailableAt;

  bool get isSubmitting => status == BusinessAuthStatus.submitting;

  bool get hasError => status == BusinessAuthStatus.failure;

  int resendCountdown([DateTime? now]) {
    final at = resendAvailableAt;
    if (at == null) return 0;

    final left = at.difference(now ?? DateTime.now()).inSeconds;

    return left > 0 ? left : 0;
  }

  BusinessAuthState copyWith({
    BusinessAuthStage? stage,
    String? phone,
    String? businessName,
    String? businessEmail,
    String? category,
    String? description,
    String? stateId,
    String? stateName,
    String? lga,
    String? lgaId,
    List<String>? targetInterests,
    DateTime? termsAcceptedAt,
    bool? contactPermissionGranted,
    bool? notificationPermissionGranted,
    BusinessAuthStatus? status,
    String? errorCode,
    String? errorMessage,
    Map<String, List<String>>? fieldErrors,
    String? maskedPhone,
    DateTime? resendAvailableAt,
    bool clearError = false,
  }) {
    return BusinessAuthState(
      stage: stage ?? this.stage,
      phone: phone ?? this.phone,
      businessName: businessName ?? this.businessName,
      businessEmail: businessEmail ?? this.businessEmail,
      category: category ?? this.category,
      description: description ?? this.description,
      stateId: stateId ?? this.stateId,
      stateName: stateName ?? this.stateName,
      lga: lga ?? this.lga,
      lgaId: lgaId ?? this.lgaId,
      targetInterests: targetInterests ?? this.targetInterests,
      termsAcceptedAt: termsAcceptedAt ?? this.termsAcceptedAt,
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
    );
  }
}
