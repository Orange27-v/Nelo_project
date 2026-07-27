import 'package:equatable/equatable.dart';
import 'package:nelo/models/bank_account.dart';

abstract class WalletEvent extends Equatable {
  const WalletEvent();

  @override
  List<Object?> get props => [];
}

class LoadWallet extends WalletEvent {}

class AddTransaction extends WalletEvent {
  final Map<String, dynamic> transaction;
  const AddTransaction(this.transaction);

  @override
  List<Object?> get props => [transaction];
}

/// Set or change where payouts land.
class PayoutAccountChanged extends WalletEvent {
  final BankAccount account;
  const PayoutAccountChanged(this.account);

  @override
  List<Object?> get props => [account];
}

/// Debit the available balance and record the payout.
///
/// Limits are re-checked in the handler as well as the UI — a screen can be
/// bypassed, the bloc cannot.
class WithdrawalRequested extends WalletEvent {
  final double amount;
  final String reference;

  const WithdrawalRequested({required this.amount, required this.reference});

  @override
  List<Object?> get props => [amount, reference];
}
