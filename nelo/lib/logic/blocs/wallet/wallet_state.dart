import 'package:equatable/equatable.dart';
import 'package:nelo/models/bank_account.dart';
import 'package:nelo/models/pending_reward.dart';

enum WalletStatus { initial, loading, success, failure }

class WalletState extends Equatable {
  final WalletStatus status;

  /// Cleared earnings the customer can withdraw right now.
  final double availableBalance;

  /// Every reward this customer has been owed, in whatever state it reached.
  /// Cleared and forfeited entries are kept so the history stays auditable —
  /// a customer who loses a reward is entitled to see which connection it was.
  final List<PendingReward> rewards;

  /// Where payouts go. Null until the customer adds an account.
  final BankAccount? payoutAccount;

  final List<Map<String, dynamic>> transactions;
  final String? error;

  const WalletState({
    this.status = WalletStatus.initial,
    this.availableBalance = 0.0,
    this.rewards = const [],
    this.payoutAccount,
    this.transactions = const [],
    this.error,
  });

  /// Rewards still inside the clearance window — visible, not withdrawable,
  /// and not guaranteed: breaking the connection forfeits them.
  List<PendingReward> get pendingRewards =>
      rewards.where((reward) => reward.isPending).toList();

  /// Derived from [pendingRewards] rather than stored, so the balance card,
  /// the withdraw screen and the ledger cannot drift apart.
  double get pendingBalance =>
      pendingRewards.fold(0.0, (sum, reward) => sum + reward.amount);

  /// When the soonest pending reward clears. Null when nothing is pending.
  DateTime? get nextClearanceAt {
    final pending = pendingRewards;
    if (pending.isEmpty) return null;
    return pending
        .map((reward) => reward.clearsAt)
        .reduce((a, b) => a.isBefore(b) ? a : b);
  }

  /// Everything earned that has not been withdrawn — available plus pending.
  /// Context only; never present this as a withdrawable figure.
  double get totalBalance => availableBalance + pendingBalance;

  bool get hasPayoutAccount => payoutAccount != null;

  @override
  List<Object?> get props => [
        status,
        availableBalance,
        rewards,
        payoutAccount,
        transactions,
        error,
      ];

  WalletState copyWith({
    WalletStatus? status,
    double? availableBalance,
    List<PendingReward>? rewards,
    BankAccount? payoutAccount,
    List<Map<String, dynamic>>? transactions,
    String? error,
  }) {
    return WalletState(
      status: status ?? this.status,
      availableBalance: availableBalance ?? this.availableBalance,
      rewards: rewards ?? this.rewards,
      payoutAccount: payoutAccount ?? this.payoutAccount,
      transactions: transactions ?? this.transactions,
      error: error ?? this.error,
    );
  }
}
