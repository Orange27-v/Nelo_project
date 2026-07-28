import 'package:equatable/equatable.dart';
import 'package:nelo/models/money.dart';
import 'package:nelo/models/wallet.dart';

sealed class WalletEvent extends Equatable {
  const WalletEvent();

  @override
  List<Object?> get props => [];
}

/// Load the balance, the pending rewards and the statement in one pass.
///
/// There is no client-side clearance sweep any more. Rewards mature on the
/// server against its own clock — a device clock is something a person can
/// move, and money that clears because somebody changed their date is not a
/// rule at all. Refreshing on resume is what makes a cleared reward appear.
class WalletRequested extends WalletEvent {
  const WalletRequested({this.silent = false});

  final bool silent;

  @override
  List<Object?> get props => [silent];
}

/// Next page of the statement.
class TransactionsRequested extends WalletEvent {
  const TransactionsRequested(this.page);

  final int page;

  @override
  List<Object?> get props => [page];
}

/// Save a payout destination. The name is resolved by the bank, not typed.
class BankAccountAdded extends WalletEvent {
  const BankAccountAdded({required this.accountNumber, required this.bank});

  final String accountNumber;
  final Bank bank;

  @override
  List<Object?> get props => [accountNumber, bank];
}

/// Withdraw.
///
/// Every bound is re-checked on the server whatever this screen allowed, so
/// a rejection here is the server's answer and is shown as such.
class WithdrawalRequested extends WalletEvent {
  const WithdrawalRequested({required this.amount, required this.account});

  final Money amount;
  final PayoutAccount account;

  @override
  List<Object?> get props => [amount, account];
}

/// Clear the last error or result so a screen can be reopened cleanly.
class WalletMessageCleared extends WalletEvent {
  const WalletMessageCleared();
}
