import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:nelo/config/constants.dart';
import 'package:nelo/logic/blocs/wallet/wallet_event.dart';
import 'package:nelo/logic/blocs/wallet/wallet_state.dart';
import 'package:nelo/models/bank_account.dart';
import 'package:nelo/models/pending_reward.dart';

class WalletBloc extends Bloc<WalletEvent, WalletState> {
  WalletBloc() : super(const WalletState()) {
    on<LoadWallet>(_onLoadWallet);
    on<AddTransaction>(_onAddTransaction);
    on<SyncConfirmed>(_onSyncConfirmed);
    on<ConnectionBroken>(_onConnectionBroken);
    on<ClearanceChecked>(_onClearanceChecked);
    on<PayoutAccountChanged>(_onPayoutAccountChanged);
    on<WithdrawalRequested>(_onWithdrawalRequested);
  }

  void _onLoadWallet(LoadWallet event, Emitter<WalletState> emit) {
    emit(state.copyWith(status: WalletStatus.loading));

    final now = DateTime.now();

    final List<Map<String, dynamic>> transactions = List.generate(12, (index) {
      final date = now.subtract(Duration(days: index, hours: index * 3));

      final isEarning = index % 3 != 1;

      return {
        'title': isEarning ? 'Reward cleared' : 'Withdrawal',
        'description': isEarning
            ? 'Connection with ${_businessNames[index % _businessNames.length]} held'
            : 'Payout to your bank account',
        'amount': isEarning ? kSyncRewardAmount : (index + 1) * 500.0,
        'date': DateFormat('yyyy-MM-dd').format(date),
        'time': DateFormat('hh:mm a').format(date),
        'isCredit': isEarning,
        'icon': isEarning ? Icons.sync : Icons.arrow_upward,
      };
    });

    // Staggered across the window so the demo wallet shows rewards at
    // different distances from clearing rather than one uniform blob.
    final rewards = List.generate(8, (index) {
      return PendingReward(
        id: 'seed-$index',
        businessId: 'biz-${index % _businessNames.length}',
        businessName: _businessNames[index % _businessNames.length],
        syncedAt: now.subtract(Duration(hours: index * 14)),
      );
    });

    emit(state.copyWith(
      status: WalletStatus.success,
      availableBalance: 18450.00,
      rewards: rewards,
      transactions: transactions,
    ));
  }

  static const _businessNames = [
    'Emeka Fashions',
    'Anna\'s Bakery',
    'Tech Hub',
    'Pet Haven',
  ];

  /// Opens a reward on a newly verified connection.
  ///
  /// One reward per business, ever. Without that a customer could sync,
  /// unsync and re-sync the same business indefinitely, which is exactly the
  /// farming behaviour the clearance window exists to stop.
  void _onSyncConfirmed(SyncConfirmed event, Emitter<WalletState> emit) {
    final alreadyRewarded =
        state.rewards.any((reward) => reward.businessId == event.businessId);
    if (alreadyRewarded) return;

    final reward = PendingReward(
      id: '${event.businessId}-${event.syncedAt.microsecondsSinceEpoch}',
      businessId: event.businessId,
      businessName: event.businessName,
      syncedAt: event.syncedAt,
    );

    emit(state.copyWith(rewards: [...state.rewards, reward]));
  }

  /// Resolves a broken connection.
  ///
  /// Only pending rewards are touched. A reward that has already cleared is
  /// money the customer has been told is theirs, so it stays theirs — the
  /// window is the enforcement point, not a rolling right to claw back.
  void _onConnectionBroken(ConnectionBroken event, Emitter<WalletState> emit) {
    if (!event.reason.forfeitsReward) return;

    var changed = false;
    final updated = state.rewards.map((reward) {
      if (reward.businessId != event.businessId || !reward.isPending) {
        return reward;
      }
      changed = true;
      return reward.asForfeited(event.reason);
    }).toList();

    if (!changed) return;
    emit(state.copyWith(rewards: updated));
  }

  /// Sweeps rewards whose window has closed with the connection intact.
  ///
  /// Anything still pending here survived the window by definition —
  /// breaks are recorded as they happen, not reconstructed at sweep time.
  void _onClearanceChecked(ClearanceChecked event, Emitter<WalletState> emit) {
    final now = event.now ?? DateTime.now();

    final matured =
        state.rewards.where((reward) => reward.hasMatured(now)).toList();
    if (matured.isEmpty) return;

    final credited =
        matured.fold(0.0, (sum, reward) => sum + reward.amount);

    final updated = state.rewards
        .map((reward) => reward.hasMatured(now) ? reward.asCleared() : reward)
        .toList();

    final receipts = matured.map((reward) {
      return {
        'title': 'Reward cleared',
        'description': 'Connection with ${reward.businessName} held',
        'amount': reward.amount,
        'date': DateFormat('yyyy-MM-dd').format(now),
        'time': DateFormat('hh:mm a').format(now),
        'isCredit': true,
        'icon': Icons.sync,
      };
    }).toList();

    emit(state.copyWith(
      rewards: updated,
      availableBalance: state.availableBalance + credited,
      transactions: [...receipts, ...state.transactions],
    ));
  }

  void _onAddTransaction(AddTransaction event, Emitter<WalletState> emit) {
    final updated = List<Map<String, dynamic>>.from(state.transactions)
      ..insert(0, event.transaction);

    final amount = event.transaction['amount'] as double;
    final isCredit = event.transaction['isCredit'] as bool;

    emit(state.copyWith(
      transactions: updated,
      availableBalance: isCredit
          ? state.availableBalance + amount
          : state.availableBalance - amount,
    ));
  }

  void _onPayoutAccountChanged(
      PayoutAccountChanged event, Emitter<WalletState> emit) {
    emit(state.copyWith(payoutAccount: event.account));
  }

  /// Debits the available balance and records the payout.
  ///
  /// Rejects anything outside the limits rather than trusting the caller —
  /// pending earnings are never spendable, and the per-transaction cap holds
  /// even if the screen is bypassed.
  void _onWithdrawalRequested(
      WithdrawalRequested event, Emitter<WalletState> emit) {
    final amount = event.amount;

    if (amount < kMinWithdrawal ||
        amount > kMaxWithdrawal ||
        amount > state.availableBalance) {
      emit(state.copyWith(
        status: WalletStatus.failure,
        error: 'Withdrawal amount is outside the allowed limits.',
      ));
      return;
    }

    final now = DateTime.now();
    final transaction = {
      'title': 'Withdrawal',
      'description': state.payoutAccount == null
          ? 'Payout to your bank account'
          : 'Payout to ${state.payoutAccount!.bankName}',
      'amount': amount,
      'date': DateFormat('yyyy-MM-dd').format(now),
      'time': DateFormat('hh:mm a').format(now),
      'isCredit': false,
      'icon': Icons.arrow_upward,
      'reference': event.reference,
    };

    emit(state.copyWith(
      status: WalletStatus.success,
      availableBalance: state.availableBalance - amount,
      transactions: [transaction, ...state.transactions],
      error: null,
    ));
  }
}

/// Convenience for seeding a demo payout account.
const BankAccount kDemoPayoutAccount = BankAccount(
  accountName: 'Chinedu Okeke',
  accountNumber: '0123456789',
  bankName: 'GTBank',
);
