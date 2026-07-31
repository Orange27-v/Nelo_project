import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/friendly_error.dart';
import 'package:nelo/data/repositories/business_repository.dart';
import 'package:nelo/models/money.dart';
import 'package:nelo/models/wallet.dart';

sealed class BusinessWalletEvent extends Equatable {
  const BusinessWalletEvent();

  @override
  List<Object?> get props => [];
}

class BusinessWalletRequested extends BusinessWalletEvent {
  const BusinessWalletRequested({this.silent = false});

  final bool silent;

  @override
  List<Object?> get props => [silent];
}

/// Start a checkout. Does not move the balance — the webhook does that.
class TopUpStarted extends BusinessWalletEvent {
  const TopUpStarted(this.amount);

  final Money amount;

  @override
  List<Object?> get props => [amount];
}

class TopUpDismissed extends BusinessWalletEvent {
  const TopUpDismissed();
}

enum BusinessWalletStatus { initial, loading, ready, failed }

class BusinessWalletState extends Equatable {
  const BusinessWalletState({
    this.status = BusinessWalletStatus.initial,
    this.wallet = BusinessWallet.empty,
    this.transactions = const [],
    this.topUps = const [],
    this.isSubmitting = false,
    this.checkout,
    this.message,
  });

  final BusinessWalletStatus status;
  final BusinessWallet wallet;
  final List<LedgerTransaction> transactions;
  final List<TopUp> topUps;

  final bool isSubmitting;

  /// The checkout that has just been created, so the screen can open it.
  final TopUp? checkout;

  final String? message;

  bool get isLoading => status == BusinessWalletStatus.loading;

  bool get hasLoaded => status == BusinessWalletStatus.ready;

  /// A merchant with no money cannot sync with anyone, and the leads screen
  /// needs to say so before they select fifty people.
  bool get canSync => wallet.syncsAffordable > 0;

  BusinessWalletState copyWith({
    BusinessWalletStatus? status,
    BusinessWallet? wallet,
    List<LedgerTransaction>? transactions,
    List<TopUp>? topUps,
    bool? isSubmitting,
    TopUp? checkout,
    String? message,
  }) =>
      BusinessWalletState(
        status: status ?? this.status,
        wallet: wallet ?? this.wallet,
        transactions: transactions ?? this.transactions,
        topUps: topUps ?? this.topUps,
        isSubmitting: isSubmitting ?? this.isSubmitting,
        // Both cleared rather than carried: a checkout re-offered on the next
        // state change would reopen a browser somebody already dismissed, and
        // a stale error reads as a new failure.
        checkout: checkout,
        message: message,
      );

  @override
  List<Object?> get props => [
        status,
        wallet,
        transactions,
        topUps,
        isSubmitting,
        checkout,
        message,
      ];
}

/// The merchant's wallet.
///
/// Separate from [WalletBloc] on purpose, and not merely because the endpoints
/// differ: the two wallets have opposite rules. A customer's money is earned
/// and paid out; a merchant's is paid in and spent, and never comes back. The
/// business wallet screen used to bind the customer's bloc, which meant a
/// merchant was shown somebody else's balance.
class BusinessWalletBloc
    extends Bloc<BusinessWalletEvent, BusinessWalletState> {
  BusinessWalletBloc({required BusinessRepository business})
      : _business = business,
        super(const BusinessWalletState()) {
    on<BusinessWalletRequested>(_onRequested);
    on<TopUpStarted>(_onTopUp);
    on<TopUpDismissed>((_, emit) => emit(state.copyWith()));
  }

  final BusinessRepository _business;

  Future<void> _onRequested(
    BusinessWalletRequested event,
    Emitter<BusinessWalletState> emit,
  ) async {
    if (!event.silent) {
      emit(state.copyWith(status: BusinessWalletStatus.loading));
    }

    try {
      final results = await Future.wait([
        _business.wallet(),
        _business.transactions(),
        _business.topUps(),
      ]);

      emit(state.copyWith(
        status: BusinessWalletStatus.ready,
        wallet: results[0] as BusinessWallet,
        transactions: results[1] as List<LedgerTransaction>,
        topUps: results[2] as List<TopUp>,
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(
        status: state.hasLoaded
            ? BusinessWalletStatus.ready
            : BusinessWalletStatus.failed,
        message: friendlyError(error),
      ));
    }
  }

  Future<void> _onTopUp(
    TopUpStarted event,
    Emitter<BusinessWalletState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true));

    try {
      final topUp = await _business.startTopUp(event.amount);

      emit(state.copyWith(isSubmitting: false, checkout: topUp));
    } on ApiException catch (error) {
      emit(state.copyWith(
        isSubmitting: false,
        message: switch (error) {
          UpstreamException() =>
            'Checkout could not be reached. Nothing has been charged.',
          NetworkException() => 'No connection. Nothing has been charged.',
          _ => friendlyError(error),
        },
      ));
    }
  }
}
