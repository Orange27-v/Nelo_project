import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:nelo/config/constants.dart';
import 'package:nelo/logic/blocs/wallet/wallet_event.dart';
import 'package:nelo/logic/blocs/wallet/wallet_state.dart';
import 'package:nelo/models/bank_account.dart';

class WalletBloc extends Bloc<WalletEvent, WalletState> {
  WalletBloc() : super(const WalletState()) {
    on<LoadWallet>(_onLoadWallet);
    on<AddTransaction>(_onAddTransaction);
    on<PayoutAccountChanged>(_onPayoutAccountChanged);
    on<WithdrawalRequested>(_onWithdrawalRequested);
  }

  void _onLoadWallet(LoadWallet event, Emitter<WalletState> emit) {
    emit(state.copyWith(status: WalletStatus.loading));

    final List<Map<String, dynamic>> transactions = List.generate(12, (index) {
      final date =
          DateTime.now().subtract(Duration(days: index, hours: index * 3));

      final isEarning = index % 3 != 1;

      return {
        'title': isEarning ? 'Earned from sync' : 'Withdrawal',
        'description': isEarning
            ? 'Sync with ${_businessNames[index % _businessNames.length]}'
            : 'Payout to your bank account',
        'amount': isEarning ? 25.0 : (index + 1) * 500.0,
        'date': DateFormat('yyyy-MM-dd').format(date),
        'time': DateFormat('hh:mm a').format(date),
        'isCredit': isEarning,
        'icon': isEarning ? Icons.sync : Icons.arrow_upward,
      };
    });

    emit(state.copyWith(
      status: WalletStatus.success,
      availableBalance: 18450.00,
      pendingBalance: 2375.00,
      transactions: transactions,
    ));
  }

  static const _businessNames = [
    'Emeka Fashions',
    'Anna\'s Bakery',
    'Tech Hub',
    'Pet Haven',
  ];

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
