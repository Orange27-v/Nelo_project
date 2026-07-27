import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/config/constants.dart';
import 'package:nelo/logic/blocs/wallet/wallet_bloc.dart';
import 'package:nelo/logic/blocs/wallet/wallet_event.dart';
import 'package:nelo/logic/blocs/wallet/wallet_state.dart';

/// Paystack will process whatever it is handed, so the limits have to hold
/// here. These cover the boundaries the UI is supposed to prevent — and that
/// the bloc must reject even if the UI is bypassed.
void main() {
  late WalletBloc bloc;

  setUp(() {
    bloc = WalletBloc()..add(LoadWallet());
  });

  tearDown(() => bloc.close());

  double available() => bloc.state.availableBalance;

  Future<void> withdraw(double amount) async {
    bloc.add(WithdrawalRequested(amount: amount, reference: 'TEST'));
    await Future<void>.delayed(Duration.zero);
  }

  test('seeds a split balance', () {
    expect(bloc.state.availableBalance, greaterThan(0));
    expect(bloc.state.pendingBalance, greaterThan(0));
    expect(bloc.state.totalBalance,
        bloc.state.availableBalance + bloc.state.pendingBalance);
  });

  test('a valid withdrawal debits available and records the payout', () async {
    final before = available();
    await withdraw(5000);

    expect(available(), before - 5000);
    expect(bloc.state.transactions.first['reference'], 'TEST');
    expect(bloc.state.transactions.first['isCredit'], isFalse);
  });

  test('rejects below the minimum', () async {
    final before = available();
    await withdraw(kMinWithdrawal - 1);

    expect(available(), before, reason: 'balance must not move');
    expect(bloc.state.status, WalletStatus.failure);
  });

  test('rejects above the per-transaction cap', () async {
    final before = available();
    await withdraw(kMaxWithdrawal + 1);

    expect(available(), before);
    expect(bloc.state.status, WalletStatus.failure);
  });

  test('rejects more than the available balance', () async {
    final before = available();
    await withdraw(before + 1);

    expect(available(), before);
    expect(bloc.state.status, WalletStatus.failure);
  });

  test('pending earnings are never withdrawable', () async {
    final before = available();
    // Ask for everything including pending — must be refused.
    await withdraw(bloc.state.totalBalance);

    expect(available(), before);
    expect(bloc.state.status, WalletStatus.failure);
  });

  test('accepts exactly the minimum', () async {
    final before = available();
    await withdraw(kMinWithdrawal);

    expect(available(), before - kMinWithdrawal);
  });
}
