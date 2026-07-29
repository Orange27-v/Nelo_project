import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/data/repositories/wallet_repository.dart';
import 'package:nelo/logic/blocs/wallet/wallet_bloc.dart';
import 'package:nelo/models/money.dart';
import 'package:nelo/screens/user/withdrawal/withdraw_screen.dart';

import '../support/wallet_fakes.dart';

/// The amount field groups digits as you type, so the parse has to strip the
/// separators back out. Getting that wrong would silently misread the amount.
///
/// The bounds shown here come from the server rather than from constants
/// compiled into the app: a screen that offers an amount the server will
/// refuse is a customer invited to withdraw and then turned down.
void main() {
  late FakeWalletRepository repository;

  setUp(() {
    repository = FakeWalletRepository(
      available: Money.fromNaira(50000),
      min: Money.fromNaira(500),
      max: Money.fromNaira(50000),
    )..savedAccounts = [fakeAccount()];
  });

  /// Builds the bloc after the test has finished configuring the repository,
  /// so the screen never renders against a balance the test has since changed.
  Future<void> pump(WidgetTester tester) async {
    final wallet = WalletBloc(wallet: repository);
    addTearDown(wallet.close);

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<WalletRepository>.value(value: repository),
        ],
        child: BlocProvider.value(
          value: wallet,
          child: const MaterialApp(home: WithdrawScreen()),
        ),
      ),
    );

    // Two frames: one for the load to be dispatched, one for it to land.
    await tester.pump();
    await tester.pump();
  }

  Future<void> type(WidgetTester tester, String amount) async {
    await tester.enterText(find.byType(TextField), amount);
    await tester.pump();
  }

  testWidgets('starts empty with the amount panel visible', (tester) async {
    await pump(tester);

    expect(find.text('Enter amount'), findsOneWidget);
    expect(find.text('₦'), findsOneWidget);
    expect(find.textContaining('Available :'), findsOneWidget);
  });

  testWidgets('groups digits as they are typed', (tester) async {
    await pump(tester);
    await type(tester, '5000');

    expect(find.text('5,000'), findsOneWidget);
  });

  testWidgets('parses a grouped amount back into the CTA', (tester) async {
    await pump(tester);
    await type(tester, '12000');

    // Proves the separators were stripped before parsing.
    expect(find.text('Withdraw ₦12,000'), findsOneWidget);
  });

  testWidgets("shows the server's limits until something is wrong",
      (tester) async {
    await pump(tester);
    expect(find.textContaining('per withdrawal'), findsOneWidget);

    await type(tester, '100');
    expect(find.textContaining('Minimum withdrawal'), findsOneWidget);
  });

  testWidgets('rejects more than the per-transaction cap', (tester) async {
    repository.max = Money.fromNaira(20000);

    await pump(tester);
    await type(tester, '99000');

    expect(find.textContaining('Maximum per withdrawal'), findsOneWidget);
  });

  testWidgets('rejects more than the available balance', (tester) async {
    repository.available = Money.fromNaira(3000);

    await pump(tester);
    await type(tester, '4000');

    expect(find.textContaining('You only have'), findsOneWidget);
  });
}
