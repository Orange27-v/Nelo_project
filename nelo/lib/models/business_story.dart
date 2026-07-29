import 'package:equatable/equatable.dart';

/// A story as its own merchant sees it.
///
/// Different from the customer's [Story] on purpose: this one carries the
/// states that only matter to the person who posted it — still encoding, still
/// awaiting moderation, taken down — and none of the signed URLs, because a
/// merchant reviewing their own posts does not need playback links that expire
/// in fifteen minutes.
class BusinessStory extends Equatable {
  const BusinessStory({
    required this.id,
    required this.kind,
    required this.status,
    required this.moderationStatus,
    required this.planTier,
    required this.views,
    required this.reactions,
    required this.shares,
    this.caption,
    this.publishedAt,
    this.expiresAt,
    this.isPinned = false,
  });

  final int id;

  /// video | image
  final String kind;

  /// uploading | ready | expired
  final String status;

  /// pending | approved | rejected
  final String moderationStatus;

  /// free | pro | max — decides how long it lives.
  final String planTier;

  final String? caption;
  final DateTime? publishedAt;
  final DateTime? expiresAt;
  final bool isPinned;

  final int views;
  final int reactions;
  final int shares;

  bool get isVideo => kind == 'video';

  bool get isEncoding => status == 'uploading';

  bool get isRejected => moderationStatus == 'rejected';

  bool get isAwaitingReview =>
      status == 'ready' && moderationStatus == 'pending';

  /// Live means all three: encoded, approved, and inside its window. A
  /// merchant must not be told a story is running when any one of those is
  /// still outstanding.
  bool get isLive =>
      status == 'ready' &&
      moderationStatus == 'approved' &&
      expiresAt != null &&
      expiresAt!.isAfter(DateTime.now());

  bool get hasEnded =>
      status == 'expired' ||
      (expiresAt != null && expiresAt!.isBefore(DateTime.now()));

  /// What the merchant should read about where this story is.
  String get statusLabel {
    if (isEncoding) return 'Processing';
    if (isRejected) return 'Not approved';
    if (isAwaitingReview) return 'Awaiting review';
    if (hasEnded) return 'Ended';

    return 'Live';
  }

  /// Time left, for a story that is running.
  Duration? get remaining {
    if (!isLive) return null;

    return expiresAt!.difference(DateTime.now());
  }

  factory BusinessStory.fromJson(Map<String, dynamic> json) => BusinessStory(
        id: json['id'] as int,
        kind: json['kind'] as String? ?? 'image',
        status: json['status'] as String? ?? 'uploading',
        moderationStatus: json['moderation_status'] as String? ?? 'pending',
        planTier: json['plan_tier'] as String? ?? 'free',
        caption: json['caption'] as String?,
        publishedAt: json['published_at'] == null
            ? null
            : DateTime.tryParse(json['published_at'].toString()),
        expiresAt: json['expires_at'] == null
            ? null
            : DateTime.tryParse(json['expires_at'].toString()),
        isPinned: json['is_pinned'] as bool? ?? false,
        views: json['views'] as int? ?? 0,
        reactions: json['reactions'] as int? ?? 0,
        shares: json['shares'] as int? ?? 0,
      );

  @override
  List<Object?> get props => [id, status, moderationStatus, expiresAt];
}

/// The reservation the backend issues before a video upload.
///
/// The signature inside is scoped to one video for a few minutes. It goes
/// straight to the uploader and is never stored.
class StoryUploadIntent extends Equatable {
  const StoryUploadIntent({required this.storyId, required this.upload});

  final int storyId;

  /// Opaque to us: endpoint, video id, library id, signature, expiry. Passed
  /// through to the TUS client rather than unpacked here, so a change at
  /// Bunny's end does not need a model change.
  final Map<String, dynamic> upload;

  factory StoryUploadIntent.fromJson(Map<String, dynamic> json) =>
      StoryUploadIntent(
        storyId: json['story_id'] as int,
        upload: (json['upload'] as Map).cast<String, dynamic>(),
      );

  @override
  List<Object?> get props => [storyId];
}
