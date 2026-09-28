import 'package:equatable/equatable.dart';

/// A merchant's story, as the feed serves it.
///
/// [mediaUrl] is signed and expires with the story, so it must be used now and
/// never cached to disk — a URL kept from a story that has ended is worthless,
/// which is what makes a one-hour story genuinely one hour.
class Story extends Equatable {
  const Story({
    required this.id,
    required this.kind,
    required this.mediaUrl,
    required this.durationSeconds,
    required this.businessId,
    required this.businessName,
    this.caption,
    this.thumbnailUrl,
    this.expiresAt,
    this.isPinned = false,
    this.businessCategory,
    this.businessIsVerified = false,
    this.hasReward = false,
    this.alreadyClaimed = false,
    this.rewardAmountKobo = 0,
  });

  final int id;

  /// video | image
  final String kind;

  /// Signed, short-lived. Do not persist.
  final String mediaUrl;
  final String? thumbnailUrl;

  final String? caption;
  final int durationSeconds;
  final DateTime? expiresAt;
  final bool isPinned;

  final int businessId;
  final String businessName;
  final String? businessCategory;
  final bool businessIsVerified;

  final bool hasReward;
  final bool alreadyClaimed;
  final int rewardAmountKobo;

  bool get isVideo => kind == 'video';

  Story copyWith({
    bool? alreadyClaimed,
  }) {
    return Story(
      id: id,
      kind: kind,
      mediaUrl: mediaUrl,
      durationSeconds: durationSeconds,
      businessId: businessId,
      businessName: businessName,
      caption: caption,
      thumbnailUrl: thumbnailUrl,
      expiresAt: expiresAt,
      isPinned: isPinned,
      businessCategory: businessCategory,
      businessIsVerified: businessIsVerified,
      hasReward: hasReward,
      alreadyClaimed: alreadyClaimed ?? this.alreadyClaimed,
      rewardAmountKobo: rewardAmountKobo,
    );
  }

  factory Story.fromJson(Map<String, dynamic> json) {
    final business = json['business'] as Map<String, dynamic>? ?? const {};
    final reward = json['reward'] as Map<String, dynamic>? ?? const {};

    return Story(
      id: json['id'] as int,
      kind: json['kind'] as String? ?? 'image',
      mediaUrl: json['media_url'] as String? ?? '',
      thumbnailUrl: json['thumbnail_url'] as String?,
      caption: json['caption'] as String?,
      durationSeconds: json['duration_seconds'] as int? ?? 5,
      expiresAt: json['expires_at'] == null
          ? null
          : DateTime.tryParse(json['expires_at'].toString()),
      isPinned: json['is_pinned'] as bool? ?? false,
      businessId: business['id'] as int? ?? 0,
      businessName: business['name'] as String? ?? '',
      businessCategory: business['category'] as String?,
      businessIsVerified: business['is_verified'] as bool? ?? false,
      hasReward: reward['has_reward'] as bool? ?? false,
      alreadyClaimed: reward['already_claimed'] as bool? ?? false,
      rewardAmountKobo: reward['amount_kobo'] as int? ?? 0,
    );
  }

  @override
  List<Object?> get props => [
        id,
        kind,
        mediaUrl,
        expiresAt,
        hasReward,
        alreadyClaimed,
        rewardAmountKobo,
      ];
}

/// The outcome of an explicit claim for a completed story view reward.
class StoryClaimResult extends Equatable {
  const StoryClaimResult({
    required this.success,
    required this.rewardKobo,
    this.message,
    this.clearsAt,
  });

  final bool success;
  final int rewardKobo;
  final String? message;
  final DateTime? clearsAt;

  factory StoryClaimResult.fromJson(Map<String, dynamic> json) =>
      StoryClaimResult(
        success: json['success'] as bool? ?? false,
        rewardKobo: json['reward_kobo'] as int? ?? 0,
        message: json['message'] as String?,
        clearsAt: json['clears_at'] == null
            ? null
            : DateTime.tryParse(json['clears_at'].toString()),
      );

  @override
  List<Object?> get props => [success, rewardKobo, message, clearsAt];
}

/// What the server credited a viewer with, after a watch heartbeat.
///
/// Not an echo of what was sent. The server clamps the reported figure against
/// the story's own length and against how long it has actually been open, so
/// this is the number the app should believe.
class StoryWatch extends Equatable {
  const StoryWatch({required this.watchedSeconds, required this.qualified});

  final int watchedSeconds;

  /// Watched enough to earn, if the campaign behind it still has budget.
  final bool qualified;

  factory StoryWatch.fromJson(Map<String, dynamic> json) => StoryWatch(
    watchedSeconds: json['watched_seconds'] as int? ?? 0,
    qualified: json['qualified'] as bool? ?? false,
  );

  @override
  List<Object?> get props => [watchedSeconds, qualified];
}
