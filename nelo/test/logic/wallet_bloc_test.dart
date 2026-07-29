import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/logic/blocs/wallet/wallet_bloc.dart';
import 'package:nelo/models/money.dart';

import '../support/wallet_fakes.dart';

/// The customer's money.
///
/// Nothing here computes a balance any more — the ledger is the server's — so
/// these are about the two things the client is still responsible for: showing
/// the truth it was given, and not lying when something goes wrong.
void main() {
  late FakeWalletRepository wallet;

  setUp(() => wallet = FakeWalletRepository());

  WalletBloc build() => WalletBloc(wallet: wallet);

  Future<WalletState> loaded(WalletBloc bloc) =>
      bloc.stream.firstWhere((state) => !state.isLoading && !state.isSubmitting);

  test('shows available and pending as the server sent them', () async {
    wallet.available = Money.fromNaira(12500);
    wallet.pendingAmount = Money.fromNaira(75);

    final bloc = build();
    final done = loaded(bloc);

    bloc.add(const WalletRequested());

    final state = await done;

    expect(state.available, Money.fromNaira(12500));
    expect(state.pendingBalance, Money.fromNaira(75));

    await bloc.close();
  });

  test('a failed refresh keeps the last known balance on screen', () async {
    wallet.available = Money.fromNaira(9000);

    final bloc = build();
    final first = loaded(bloc);
    bloc.add(const WalletRequested());
    await first;

    wallet.failure = const NetworkException();

    final second = loaded(bloc);
    bloc.add(const WalletRequested(silent: true));

    final state = await second;

    // A blank balance is more alarming than a stale one, and the customer has
    // not lost any money just because the network blinked.
    expect(state.status, isNot(WalletStatus.failed));
    expect(state.available, Money.fromNaira(9000));

    await bloc.close();
  });

  test('a first load with nothing to keep shows the error', () async {
    wallet.failure = const NetworkException();

    final bloc = build();
    final done = loaded(bloc);

    bloc.add(const WalletRequested());

    expect((await done).status, WalletStatus.failed);

    await bloc.close();
  });

  group('withdrawing', () {
    test('sends kobo and reports the payout as accepted', () async {
      wallet.savedAccounts = [fakeAccount()];

      final bloc = build();
      final first = loaded(bloc);
      bloc.add(const WalletRequested());
      await first;

      final done = loaded(bloc);

      bloc.add(WithdrawalRequested(
        amount: Money.fromNaira(5000),
        account: fakeAccount(),
      ));

      final state = await done;

      expect(state.outcome, WithdrawalOutcome.accepted);
      // Integer kobo the whole way. A float crossing this boundary is a
      // rounding error in somebody's payout.
      expect(wallet.withdrawn?.kobo, 500000);

      await bloc.close();
    });

    test('says under review rather than sent when a human has to look',
        () async {
      wallet.savedAccounts = [fakeAccount()];
      wallet.underReview = true;

      final bloc = build();
      final first = loaded(bloc);
      bloc.add(const WalletRequested());
      await first;

      final done = loaded(bloc);

      bloc.add(WithdrawalRequested(
        amount: Money.fromNaira(40000),
        account: fakeAccount(),
      ));

      // Telling somebody their money is on its way when nobody has started
      // sending it is the kind of small lie that costs a support call.
      expect((await done).outcome, WithdrawalOutcome.underReview);

      await bloc.close();
    });

    test('turns insufficient funds into the shortfall, not a generic error',
        () async {
      wallet.failure = InsufficientFundsException(
        available: Money.fromNaira(1200),
        required_: Money.fromNaira(5000),
        shortfall: Money.fromNaira(3800),
        message: 'raw server text',
      );

      final bloc = build();
      final done = loaded(bloc);

      bloc.add(WithdrawalRequested(
        amount: Money.fromNaira(5000),
        account: fakeAccount(),
      ));

      final state = await done;

      expect(state.outcome, WithdrawalOutcome.rejected);
      expect(state.message, contains('₦3,800'));

      await bloc.close();
    });

    test('names the reason a withdrawal in flight blocks another', () async {
      wallet.failure = const ConflictException(
        code: 'withdrawal_in_flight',
        message: 'raw server text',
      );

      final bloc = build();
      final done = loaded(bloc);

      bloc.add(WithdrawalRequested(
        amount: Money.fromNaira(5000),
        account: fakeAccount(),
      ));

      final state = await done;

      // Each refusal has a different next step, which is why they are not
      // collapsed into "could not withdraw".
      expect(state.message, contains('already have a withdrawal'));

      await bloc.close();
    });

    test('a network failure states plainly that no money moved', () async {
      wallet.failure = const NetworkException();

      final bloc = build();
      final done = loaded(bloc);

      bloc.add(WithdrawalRequested(
        amount: Money.fromNaira(5000),
        account: fakeAccount(),
      ));

      expect((await done).message, contains('has not moved'));

      await bloc.close();
    });
  });

  test('prefers a payable account as the default destination', () async {
    wallet.savedAccounts = [
      fakeAccount(isPayable: false),
      fakeAccount(isPayable: true),
    ];

    final bloc = build();
    final done = loaded(bloc);

    bloc.add(const WalletRequested());

    final state = await done;

    // An account with no transfer recipient yet is not a destination — it is
    // a pending one, and defaulting to it would fail at the last step.
    expect(state.payoutAccount?.isPayable, isTrue);

    await bloc.close();
  });
}
