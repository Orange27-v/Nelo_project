import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/friendly_error.dart';
import 'package:nelo/data/repositories/wallet_repository.dart';
import 'package:nelo/models/wallet.dart';

import 'wallet_event.dart';
import 'wallet_state.dart';

export 'wallet_event.dart';
export 'wallet_state.dart';

/// The customer's wallet.
///
/// This used to simulate the whole thing on the device — rewards maturing
/// against the phone's clock, a balance accumulated in Dart. None of that
/// survives: the ledger is double-entry and lives on the server, the clearance
/// sweep runs there, and every figure on screen is one the server computed.
/// A second place that adds up money is a second place that can be wrong, and
/// it would be the one the customer is looking at.
class WalletBloc extends Bloc<WalletEvent, WalletState> {
  WalletBloc({required WalletRepository wallet})
      : _wallet = wallet,
        super(const WalletState()) {
    on<WalletRequested>(_onRequested);
    on<TransactionsRequested>(_onTransactions);
    on<BankAccountAdded>(_onBankAccountAdded);
    on<WithdrawalRequested>(_onWithdrawal);
    on<WalletMessageCleared>(
      (_, emit) => emit(state.copyWith(outcome: WithdrawalOutcome.none)),
    );
  }

  final WalletRepository _wallet;

  Future<void> _onRequested(
    WalletRequested event,
    Emitter<WalletState> emit,
  ) async {
    if (!event.silent) emit(state.copyWith(status: WalletStatus.loading));

    try {
      // One pass rather than four sequential round trips: the screen shows all
      // of it at once, and a balance that arrives seconds before its own
      // statement reads as a glitch.
      final results = await Future.wait([
        _wallet.summary(),
        _wallet.pending(),
        _wallet.transactions(),
        _wallet.bankAccounts(),
      ]);

      emit(state.copyWith(
        status: WalletStatus.ready,
        summary: results[0] as WalletSummary,
        pending: results[1] as List<PendingReward>,
        transactions: results[2] as List<LedgerTransaction>,
        accounts: results[3] as List<PayoutAccount>,
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(
        // A failed refresh keeps the last known figures on screen. A first
        // load with nothing to keep is the only one that gets an error page —
        // a blank balance is more alarming than a stale one.
        status: state.hasLoaded ? WalletStatus.ready : WalletStatus.failed,
        message: friendlyError(error),
      ));
    }
  }

  Future<void> _onTransactions(
    TransactionsRequested event,
    Emitter<WalletState> emit,
  ) async {
    try {
      final page = await _wallet.transactions(page: event.page);

      emit(state.copyWith(
        transactions:
            event.page == 1 ? page : [...state.transactions, ...page],
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(message: friendlyError(error)));
    }
  }

  Future<void> _onBankAccountAdded(
    BankAccountAdded event,
    Emitter<WalletState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true));

    try {
      await _wallet.addBankAccount(
        accountNumber: event.accountNumber,
        bank: event.bank,
      );

      emit(state.copyWith(
        isSubmitting: false,
        accounts: await _wallet.bankAccounts(),
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(isSubmitting: false, message: _readable(error)));
    }
  }

  Future<void> _onWithdrawal(
    WithdrawalRequested event,
    Emitter<WalletState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, outcome: WithdrawalOutcome.none));

    try {
      final payout = await _wallet.withdraw(
        amount: event.amount,
        account: event.account,
      );

      emit(state.copyWith(
        isSubmitting: false,
        payout: payout,
        outcome: payout.underReview
            ? WithdrawalOutcome.underReview
            : WithdrawalOutcome.accepted,
      ));

      // The balance moved the moment the server accepted, so the card behind
      // the result screen must not still be showing the old figure.
      add(const WalletRequested(silent: true));
    } on ApiException catch (error) {
      emit(state.copyWith(
        isSubmitting: false,
        outcome: WithdrawalOutcome.rejected,
        message: _readable(error),
      ));
    }
  }

  /// The server's refusal, in words a customer can act on.
  ///
  /// Every one of these is a real state the payout rules produce, and each
  /// has a different next step — which is why they are not collapsed into
  /// "could not withdraw".
  String _readable(ApiException error) => switch (error) {
        InsufficientFundsException(:final available, :final shortfall) =>
          'You have ${available.formatGrouped()} available — '
              '${shortfall.formatGrouped()} short.',
        ConflictException(:final code, :final message) => switch (code) {
            'below_minimum' => 'That is below the minimum withdrawal. $message',
            'above_maximum' =>
              'That is above the maximum for one withdrawal. $message',
            'daily_limit_reached' =>
              "You have reached today's withdrawal limit. $message",
            'withdrawal_in_flight' =>
              'You already have a withdrawal in progress. Wait for it to '
                  'finish before starting another.',
            'account_not_payable' =>
              'That account is not ready yet. Remove it and add it again.',
            'account_not_yours' => 'That account is not on your profile.',
            _ => message,
          },
        UpstreamException() =>
          'The bank could not be reached. Your money has not moved — try '
              'again shortly.',
        NetworkException() => 'No connection. Your money has not moved.',
        _ => friendlyError(error),
      };
}
