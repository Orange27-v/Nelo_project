import 'package:equatable/equatable.dart';
import 'package:nelo/models/bank_account.dart';
import 'package:nelo/models/pending_reward.dart';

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

/// A mutual sync was verified, opening a reward on that connection.
///
/// This does not credit anything. It starts the clearance window; the reward
/// is only earned if the connection is still standing when the window closes.
class SyncConfirmed extends WalletEvent {
  final String businessId;
  final String businessName;
  final DateTime syncedAt;

  const SyncConfirmed({
    required this.businessId,
    required this.businessName,
    required this.syncedAt,
  });

  @override
  List<Object?> get props => [businessId, businessName, syncedAt];
}

/// A synced connection ended. Forfeits the pending reward unless the break
/// was the business's doing.
class ConnectionBroken extends WalletEvent {
  final String businessId;
  final ConnectionBreak reason;

  const ConnectionBroken({required this.businessId, required this.reason});

  @override
  List<Object?> get props => [businessId, reason];
}

/// Sweep matured rewards into the available balance.
///
/// [now] is injectable so the sweep can be tested without waiting five days;
/// production passes nothing and uses the wall clock.
class ClearanceChecked extends WalletEvent {
  final DateTime? now;

  const ClearanceChecked({this.now});

  @override
  List<Object?> get props => [now];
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
