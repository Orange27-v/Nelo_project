import 'package:equatable/equatable.dart';

/// A customer as a merchant may see them, before any connection exists.
///
/// There is no phone number on this model because there is none in the
/// payload, and there must never be one: a number is released at mutual
/// acceptance through the connection, with a disclosure recorded. If lead
/// search ever appeared to carry one, that would be a leak rather than a
/// feature — which is why this is a closed set of fields and not a passthrough
/// of whatever the API sent.
class Lead extends Equatable {
  const Lead({
    required this.id,
    required this.name,
    this.city,
    this.state,
    this.interests = const [],
    this.lastActiveAt,
    this.memberSince,
  });

  final int id;
  final String name;

  /// City only. The exact address is nobody's business, and the LGA is what
  /// targeting actually uses.
  final String? city;
  final String? state;

  /// The categories this person chose. A merchant may only reach somebody
  /// whose interests overlap their audience, so this is the consent boundary
  /// made visible rather than a profile detail.
  final List<String> interests;

  final DateTime? lastActiveAt;
  final DateTime? memberSince;

  String get location => [city, state].whereType<String>().join(', ');

  factory Lead.fromJson(Map<String, dynamic> json) => Lead(
        id: json['id'] as int,
        name: json['name'] as String? ?? '',
        city: json['city'] as String?,
        state: json['state'] as String?,
        interests: (json['interests'] as List?)
                ?.map((interest) => interest.toString())
                .toList(growable: false) ??
            const [],
        lastActiveAt: json['last_active_at'] == null
            ? null
            : DateTime.tryParse(json['last_active_at'].toString()),
        memberSince: json['member_since'] == null
            ? null
            : DateTime.tryParse(json['member_since'].toString()),
      );

  /// The untyped shape [SyncCard] still reads.
  Map<String, dynamic> toCardData() => {
        'id': id,
        'name': name,
        'category': interests.isEmpty ? 'N/A' : interests.first,
        'location': location,
      };

  @override
  List<Object?> get props => [id, name, city, state];
}

/// The result of asking several customers at once.
///
/// Bulk is per-customer rather than all-or-nothing: one lead who has since
/// paused their earnings should not sink a batch of fifty. The skipped list is
/// surfaced rather than reduced to a count, because each reason has a
/// different answer — an outside-audience skip means retarget, a paused one
/// means try later, and an already-connected one is not a problem at all.
class BulkSyncResult extends Equatable {
  const BulkSyncResult({required this.sent, required this.skipped});

  final int sent;
  final List<SkippedLead> skipped;

  factory BulkSyncResult.fromJson(Map<String, dynamic> json) => BulkSyncResult(
        sent: json['sent'] as int? ?? 0,
        skipped: (json['skipped'] as List?)
                ?.map((item) =>
                    SkippedLead.fromJson((item as Map).cast<String, dynamic>()))
                .toList(growable: false) ??
            const [],
      );

  @override
  List<Object?> get props => [sent, skipped];
}

class SkippedLead extends Equatable {
  const SkippedLead({required this.userId, required this.reason});

  final int userId;

  /// The server's stable code. Branch on this, never on prose.
  final String reason;

  /// What the merchant should understand, and what to do about it.
  String get explanation => switch (reason) {
        'already_connected' => 'already synced with you',
        'already_answered' => 'has already answered a request',
        'not_reachable' => 'is not accepting syncs right now',
        'outside_chosen_categories' => 'is outside your audience',
        'business_suspended' => 'could not be asked — your account is on hold',
        _ => 'could not be asked',
      };

  factory SkippedLead.fromJson(Map<String, dynamic> json) => SkippedLead(
        userId: json['user_id'] as int? ?? 0,
        reason: json['reason'] as String? ?? '',
      );

  @override
  List<Object?> get props => [userId, reason];
}

/// The merchant dashboard, in one payload.
class BusinessHome extends Equatable {
  const BusinessHome({
    required this.syncedCustomers,
    required this.requestsAwaitingYou,
    required this.requestsYouSent,
    required this.liveStories,
    required this.recent,
    this.acceptanceRate,
  });

  final int syncedCustomers;
  final int requestsAwaitingYou;
  final int requestsYouSent;
  final int liveStories;

  /// Null before anything has been answered. "0%" and "no data yet" are
  /// different claims, and only the second is true for a new merchant.
  final int? acceptanceRate;

  final List<RecentSync> recent;

  factory BusinessHome.fromJson(Map<String, dynamic> json) {
    final summary =
        (json['summary'] as Map?)?.cast<String, dynamic>() ?? const {};

    return BusinessHome(
      syncedCustomers: summary['synced_customers'] as int? ?? 0,
      requestsAwaitingYou: summary['requests_awaiting_you'] as int? ?? 0,
      requestsYouSent: summary['requests_you_sent'] as int? ?? 0,
      liveStories: summary['live_stories'] as int? ?? 0,
      acceptanceRate: summary['acceptance_rate'] as int?,
      recent: (json['recent'] as List?)
              ?.map((item) =>
                  RecentSync.fromJson((item as Map).cast<String, dynamic>()))
              .toList(growable: false) ??
          const [],
    );
  }

  static const empty = BusinessHome(
    syncedCustomers: 0,
    requestsAwaitingYou: 0,
    requestsYouSent: 0,
    liveStories: 0,
    recent: [],
  );

  @override
  List<Object?> get props => [
        syncedCustomers,
        requestsAwaitingYou,
        requestsYouSent,
        liveStories,
        acceptanceRate,
        recent,
      ];
}

/// A customer who recently synced. Deliberately no phone number: the merchant
/// received it once at acceptance and wrote it to their device, and repeating
/// it here would be a second disclosure with no second consent behind it.
class RecentSync extends Equatable {
  const RecentSync({
    required this.id,
    required this.name,
    required this.syncedAt,
    this.city,
  });

  final int id;
  final String name;
  final String? city;
  final DateTime syncedAt;

  factory RecentSync.fromJson(Map<String, dynamic> json) => RecentSync(
        id: json['id'] as int,
        name: json['name'] as String? ?? '',
        city: json['city'] as String?,
        syncedAt: DateTime.parse(json['synced_at'].toString()),
      );

  @override
  List<Object?> get props => [id, name, syncedAt];
}
