import 'package:equatable/equatable.dart';
import 'package:nelo/config/constants.dart';

/// How a synced connection ended.
enum ConnectionBreak {
  /// The customer removed the business from their contacts.
  customerUnsynced,

  /// The customer blocked the business.
  customerBlocked,

  /// The saved contact could not be confirmed as still present.
  verificationFailed,

  /// The business dropped the customer.
  businessRemoved,
}

extension ConnectionBreakRules on ConnectionBreak {
  /// Whether the break costs the customer the reward.
  ///
  /// Everything the customer controls forfeits. A business dropping the
  /// customer does not — otherwise a business could take the connection,
  /// drop it inside the window, and keep its money.
  bool get forfeitsReward => this != ConnectionBreak.businessRemoved;
}

/// Identity for a business inside the sync screens' untyped maps.
///
/// "One reward per business, ever" is only as good as this identity, and a
/// display name is a weak key — two businesses can share one. Prefers a real
/// id when the map carries one, so swapping to backend ids later is a
/// one-line change here rather than a hunt through the screens.
String businessIdFrom(Map<String, dynamic> business) {
  final id = business['id'] ?? business['businessId'] ?? business['name'];
  return id?.toString() ?? '';
}

enum RewardStatus { pending, cleared, forfeited }

/// A reward owed for one verified connection.
///
/// The reward is for a connection that *holds*, not for handing over a
/// contact: it clears only if the window elapses with the connection still
/// standing. That is the whole point of the clearance window — it is a
/// condition, not a payment delay.
class PendingReward extends Equatable {
  const PendingReward({
    required this.id,
    required this.businessId,
    required this.businessName,
    required this.syncedAt,
    this.amount = kSyncRewardAmount,
    this.status = RewardStatus.pending,
    this.forfeitReason,
  });

  final String id;
  final String businessId;
  final String businessName;
  final DateTime syncedAt;
  final double amount;
  final RewardStatus status;

  /// Set only when [status] is [RewardStatus.forfeited].
  final ConnectionBreak? forfeitReason;

  /// Earliest moment this can clear, assuming the connection survives.
  DateTime get clearsAt =>
      syncedAt.add(const Duration(days: kEarningsClearanceDays));

  bool get isPending => status == RewardStatus.pending;

  /// Whole days left in the window, floored at zero.
  int daysRemaining(DateTime now) {
    final left = clearsAt.difference(now);
    return left.isNegative ? 0 : left.inDays;
  }

  /// The window has elapsed and nothing broke the connection, so this is
  /// ready to clear.
  bool hasMatured(DateTime now) => isPending && !now.isBefore(clearsAt);

  PendingReward asCleared() => _copyWith(status: RewardStatus.cleared);

  PendingReward asForfeited(ConnectionBreak reason) => _copyWith(
        status: RewardStatus.forfeited,
        forfeitReason: reason,
      );

  PendingReward _copyWith({
    RewardStatus? status,
    ConnectionBreak? forfeitReason,
  }) {
    return PendingReward(
      id: id,
      businessId: businessId,
      businessName: businessName,
      syncedAt: syncedAt,
      amount: amount,
      status: status ?? this.status,
      forfeitReason: forfeitReason ?? this.forfeitReason,
    );
  }

  @override
  List<Object?> get props => [
        id,
        businessId,
        businessName,
        syncedAt,
        amount,
        status,
        forfeitReason,
      ];
}
