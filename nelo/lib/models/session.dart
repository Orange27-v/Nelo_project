import 'package:equatable/equatable.dart';
import 'package:nelo/config/legal_documents.dart';

/// Where the signup funnel resumes.
///
/// The server decides this, not the app. `SessionResource::nextStep()` answers
/// "what is still missing" by looking at the account, so a funnel abandoned on
/// one device picks up in the same place on another — and the client stops
/// having to keep its own idea of how far someone got.
enum OnboardingStep {
  location,
  interests,
  profile,
  terms,
  contactPermission,
  done;

  static OnboardingStep fromJson(Object? value) => switch (value) {
        'location' => OnboardingStep.location,
        'interests' => OnboardingStep.interests,
        'profile' => OnboardingStep.profile,
        'terms' => OnboardingStep.terms,
        'contact_permission' => OnboardingStep.contactPermission,
        'done' => OnboardingStep.done,
        // An unknown step means the server added one this build does not know
        // about. Sending someone back to the start of the funnel is wrong, and
        // pretending they are finished is worse — treat it as the earliest
        // point so the server can re-answer as they progress.
        _ => OnboardingStep.location,
      };

  bool get isComplete => this == OnboardingStep.done;
}

/// Which side of the marketplace this session is using.
///
/// A token is minted for one profile. Switching mints a new one rather than
/// widening the one in hand, so this is a property of the session and not a
/// preference that can be toggled client-side.
enum SessionProfile {
  customer,
  business;

  static SessionProfile fromJson(Object? value) =>
      value == 'business' ? SessionProfile.business : SessionProfile.customer;

  String get wire => name;
}

/// The account, as the server sees it.
class SessionUser extends Equatable {
  const SessionUser({
    required this.id,
    required this.phone,
    this.name,
    this.gender,
    this.dateOfBirth,
    this.bio,
    this.state,
    this.lga,
    this.interests = const [],
    this.allowSyncing = true,
    this.pauseEarnings = false,
    this.contactPermission = false,
    this.notificationPermission = false,
    this.hasBusinessProfile = false,
  });

  final int id;
  final String phone;
  final String? name;
  final String? gender;
  final DateTime? dateOfBirth;
  final String? bio;
  final String? state;
  final String? lga;

  /// Names, for display. The API takes slugs when writing them.
  final List<String> interests;

  final bool allowSyncing;
  final bool pauseEarnings;
  final bool contactPermission;
  final bool notificationPermission;
  final bool hasBusinessProfile;

  factory SessionUser.fromJson(Map<String, dynamic> json) => SessionUser(
        id: json['id'] as int,
        phone: json['phone'] as String,
        name: json['name'] as String?,
        gender: json['gender'] as String?,
        dateOfBirth: json['dob'] == null
            ? null
            : DateTime.tryParse(json['dob'].toString()),
        bio: json['bio'] as String?,
        state: json['state'] as String?,
        lga: json['lga'] as String?,
        interests: (json['interests'] as List?)
                ?.map((i) => i.toString())
                .toList(growable: false) ??
            const [],
        allowSyncing: json['allow_syncing'] as bool? ?? true,
        pauseEarnings: json['pause_earnings'] as bool? ?? false,
        contactPermission: json['contact_permission'] as bool? ?? false,
        notificationPermission: json['notification_permission'] as bool? ?? false,
        hasBusinessProfile: json['has_business_profile'] as bool? ?? false,
      );

  /// Location as one line, for a settings row.
  String get location => [lga, state].whereType<String>().join(', ');

  /// "Fashion & Apparel, Shoes +2" — sized for a settings row value.
  String get interestSummary {
    if (interests.isEmpty) return '';
    if (interests.length <= 2) return interests.join(', ');

    return '${interests.take(2).join(', ')} +${interests.length - 2}';
  }

  @override
  List<Object?> get props => [
        id,
        phone,
        name,
        gender,
        dateOfBirth,
        bio,
        state,
        lga,
        interests,
        allowSyncing,
        pauseEarnings,
        contactPermission,
        notificationPermission,
        hasBusinessProfile,
      ];
}

/// The merchant profile attached to the account, when there is one.
class SessionBusiness extends Equatable {
  const SessionBusiness({
    required this.id,
    required this.name,
    required this.category,
    this.tagline,
    this.state,
    this.lga,
    this.verificationTier = 'none',
    this.isVerified = false,
  });

  final int id;
  final String name;
  final String category;
  final String? tagline;
  final String? state;
  final String? lga;
  final String verificationTier;
  final bool isVerified;

  factory SessionBusiness.fromJson(Map<String, dynamic> json) => SessionBusiness(
        id: json['id'] as int,
        name: json['name'] as String,
        category: json['category'] as String? ?? '',
        tagline: json['tagline'] as String?,
        state: json['state'] as String?,
        lga: json['lga'] as String?,
        verificationTier: json['verification_tier'] as String? ?? 'none',
        isVerified: json['is_verified'] as bool? ?? false,
      );

  String get location => [lga, state].whereType<String>().join(', ');

  @override
  List<Object?> get props =>
      [id, name, category, tagline, state, lga, verificationTier, isVerified];
}

/// One signed-in session.
///
/// [token] is only present on the response that created it — `GET /session`
/// returns null there, because the app already holds it and re-sending a
/// bearer token in a response body is a good way to end up logging it.
class Session extends Equatable {
  const Session({
    required this.user,
    required this.profile,
    required this.nextStep,
    this.business,
    this.token,
    this.legalVersion,
  });

  final SessionUser user;
  final SessionProfile profile;
  final OnboardingStep nextStep;
  final SessionBusiness? business;
  final String? token;

  /// The version of the terms currently in force, per the server.
  ///
  /// The app bundles the legal text, and the server stamps its own version on
  /// acceptance — so the two can drift. Comparing them is what stops somebody
  /// being recorded as accepting a version of the terms this build never
  /// displayed.
  final String? legalVersion;

  factory Session.fromJson(Map<String, dynamic> json) => Session(
        user: SessionUser.fromJson(json['user'] as Map<String, dynamic>),
        profile: SessionProfile.fromJson(json['profile']),
        nextStep: OnboardingStep.fromJson(json['next_step']),
        business: json['business'] is Map<String, dynamic>
            ? SessionBusiness.fromJson(json['business'] as Map<String, dynamic>)
            : null,
        token: json['token'] as String?,
        legalVersion: json['legal_version'] as String?,
      );

  /// Whether this build is too old to collect consent.
  ///
  /// True only when the server is on a version this app does not carry the
  /// text for. Unknown versions are treated as fine: a server that stopped
  /// sending the field must not lock everybody out of the funnel.
  bool get needsAppUpdateForTerms {
    final server = legalVersion;

    return server != null && server != kLegalVersion;
  }

  bool get isOnboarded => nextStep.isComplete;

  bool get isBusiness => profile == SessionProfile.business;

  Session copyWith({
    SessionUser? user,
    SessionProfile? profile,
    OnboardingStep? nextStep,
    SessionBusiness? business,
  }) =>
      Session(
        user: user ?? this.user,
        profile: profile ?? this.profile,
        nextStep: nextStep ?? this.nextStep,
        business: business ?? this.business,
        token: token,
        legalVersion: legalVersion,
      );

  @override
  List<Object?> get props =>
      [user, profile, nextStep, business, legalVersion];
}
