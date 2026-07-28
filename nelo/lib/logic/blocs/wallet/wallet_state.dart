import 'package:equatable/equatable.dart';
import 'package:nelo/models/money.dart';
import 'package:nelo/models/wallet.dart';

enum WalletStatus { initial, loading, ready, failed }

/// How a withdrawal ended, for the screen that has to say something about it.
enum WithdrawalOutcome { none, accepted, underReview, rejected }

class WalletState extends Equatable {
  const WalletState({
    this.status = WalletStatus.initial,
    this.summary = WalletSummary.empty,
    this.pending = const [],
    this.transactions = const [],
    this.accounts = const [],
    this.banks = const [],
    this.message,
    this.isSubmitting = false,
    this.outcome = WithdrawalOutcome.none,
    this.payout,
  });

  final WalletStatus status;

  /// Every figure here is the server's. Nothing on the device adds up rewards.
  final WalletSummary summary;

  final List<PendingReward> pending;
  final List<LedgerTransaction> transactions;
  final List<PayoutAccount> accounts;
  final List<Bank> banks;

  /// The server's own words when something was refused.
  final String? message;

  final bool isSubmitting;
  final WithdrawalOutcome outcome;

  /// The accepted request, if there is one to track.
  final PayoutRequest? payout;

  Money get available => summary.available;

  Money get pendingBalance => summary.pending;

  /// Where a payout would go by default: the first destination that can
  /// actually be paid to. An account with no transfer recipient yet is not a
  /// destination, it is a pending one.
  PayoutAccount? get payoutAccount =>
      accounts.where((account) => account.isPayable).firstOrNull ??
      accounts.firstOrNull;

  bool get hasPayoutAccount => payoutAccount != null;

  /// When the soonest pending reward clears. Null when nothing is pending.
  DateTime? get nextClearanceAt => pending.isEmpty
      ? null
      : pending
          .map((reward) => reward.clearsAt)
          .reduce((a, b) => a.isBefore(b) ? a : b);

  bool get isLoading => status == WalletStatus.loading;

  bool get hasLoaded => status == WalletStatus.ready;

  WalletState copyWith({
    WalletStatus? status,
    WalletSummary? summary,
    List<PendingReward>? pending,
    List<LedgerTransaction>? transactions,
    List<PayoutAccount>? accounts,
    List<Bank>? banks,
    String? message,
    bool? isSubmitting,
    WithdrawalOutcome? outcome,
    PayoutRequest? payout,
  }) =>
      WalletState(
        status: status ?? this.status,
        summary: summary ?? this.summary,
        pending: pending ?? this.pending,
        transactions: transactions ?? this.transactions,
        accounts: accounts ?? this.accounts,
        banks: banks ?? this.banks,
        // Not carried forward: a stale error re-shown on the next state
        // change reads as a new failure.
        message: message,
        isSubmitting: isSubmitting ?? this.isSubmitting,
        outcome: outcome ?? this.outcome,
        payout: payout ?? this.payout,
      );

  @override
  List<Object?> get props => [
        status,
        summary,
        pending,
        transactions,
        accounts,
        banks,
        message,
        isSubmitting,
        outcome,
        payout,
      ];
}
