import 'package:equatable/equatable.dart';
import 'package:nelo/models/money.dart';

/// One reward's worth of the activity feed.
class ActivityEntry extends Equatable {
  const ActivityEntry({
    required this.id,
    required this.business,
    required this.status,
    required this.amount,
    required this.syncedAt,
    required this.clearsAt,
    required this.daysRemaining,
    this.forfeitReason,
  });

  final int id;
  final String business;

  /// pending | cleared | forfeited
  final String status;
  final Money amount;
  final DateTime syncedAt;
  final DateTime clearsAt;
  final int daysRemaining;
  final String? forfeitReason;

  bool get isPending => status == 'pending';

  bool get isCleared => status == 'cleared';

  bool get isForfeited => status == 'forfeited';

  factory ActivityEntry.fromJson(Map<String, dynamic> json) => ActivityEntry(
        id: json['id'] as int,
        business: json['business'] as String? ?? '',
        status: json['status'] as String,
        amount: Money.fromJson(json['amount_kobo']),
        syncedAt: DateTime.parse(json['synced_at'] as String),
        clearsAt: DateTime.parse(json['clears_at'] as String),
        daysRemaining: json['days_remaining'] as int? ?? 0,
        forfeitReason: json['forfeit_reason'] as String?,
      );

  @override
  List<Object?> get props => [id, status, amount, daysRemaining];
}

/// Everything the home screen renders, from one call.
class CustomerHome extends Equatable {
  const CustomerHome({
    required this.available,
    required this.pending,
    required this.canWithdraw,
    required this.activeConnections,
    required this.pendingRewards,
    required this.requestsAwaitingYou,
    required this.rewardAmount,
    required this.clearanceDays,
    this.activity = const [],
  });

  /// Withdrawable now.
  final Money available;

  /// Earned but still inside its clearance window. Not money yet — a
  /// connection that breaks first forfeits it.
  final Money pending;

  final bool canWithdraw;
  final int activeConnections;
  final int pendingRewards;

  /// Drives the badge on the Syncs tab.
  final int requestsAwaitingYou;

  /// What one held connection pays, and how long it has to hold. Both come
  /// from the server so the copy on screen cannot drift from the rule.
  final Money rewardAmount;
  final int clearanceDays;

  final List<ActivityEntry> activity;

  factory CustomerHome.fromJson(Map<String, dynamic> json) {
    final wallet = json['wallet'] as Map<String, dynamic>;
    final summary = json['summary'] as Map<String, dynamic>;

    return CustomerHome(
      available: Money.fromJson(wallet['available_kobo']),
      pending: Money.fromJson(wallet['pending_kobo']),
      canWithdraw: wallet['can_withdraw'] as bool? ?? false,
      activeConnections: summary['active_connections'] as int? ?? 0,
      pendingRewards: summary['pending_rewards'] as int? ?? 0,
      requestsAwaitingYou: summary['requests_awaiting_you'] as int? ?? 0,
      rewardAmount: Money.fromJson(summary['reward_kobo']),
      clearanceDays: summary['clearance_days'] as int? ?? 5,
      activity: (json['activity'] as List? ?? [])
          .map((e) => ActivityEntry.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  @override
  List<Object?> get props => [
        available,
        pending,
        canWithdraw,
        activeConnections,
        pendingRewards,
        requestsAwaitingYou,
        activity,
      ];
}
