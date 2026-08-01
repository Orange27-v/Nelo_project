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

  bool get isVideo => kind == 'video';

  factory Story.fromJson(Map<String, dynamic> json) {
    final business = json['business'] as Map<String, dynamic>? ?? const {};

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
    );
  }

  @override
  List<Object?> get props => [id, kind, mediaUrl, expiresAt];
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
