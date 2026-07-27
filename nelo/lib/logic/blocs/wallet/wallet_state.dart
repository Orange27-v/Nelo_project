import 'package:equatable/equatable.dart';
import 'package:nelo/models/bank_account.dart';

enum WalletStatus { initial, loading, success, failure }

class WalletState extends Equatable {
  final WalletStatus status;

  /// Cleared earnings the customer can withdraw right now.
  final double availableBalance;

  /// Earnings still inside the verification window. Visible, but not
  /// withdrawable until they clear.
  final double pendingBalance;

  /// Where payouts go. Null until the customer adds an account.
  final BankAccount? payoutAccount;

  final List<Map<String, dynamic>> transactions;
  final String? error;

  const WalletState({
    this.status = WalletStatus.initial,
    this.availableBalance = 0.0,
    this.pendingBalance = 0.0,
    this.payoutAccount,
    this.transactions = const [],
    this.error,
  });

  /// Everything earned that has not been withdrawn — available plus pending.
  /// Context only; never present this as a withdrawable figure.
  double get totalBalance => availableBalance + pendingBalance;

  bool get hasPayoutAccount => payoutAccount != null;

  @override
  List<Object?> get props => [
        status,
        availableBalance,
        pendingBalance,
        payoutAccount,
        transactions,
        error,
      ];

  WalletState copyWith({
    WalletStatus? status,
    double? availableBalance,
    double? pendingBalance,
    BankAccount? payoutAccount,
    List<Map<String, dynamic>>? transactions,
    String? error,
  }) {
    return WalletState(
      status: status ?? this.status,
      availableBalance: availableBalance ?? this.availableBalance,
      pendingBalance: pendingBalance ?? this.pendingBalance,
      payoutAccount: payoutAccount ?? this.payoutAccount,
      transactions: transactions ?? this.transactions,
      error: error ?? this.error,
    );
  }
}
