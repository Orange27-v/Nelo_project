import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/logic/blocs/wallet/wallet_bloc.dart';
import 'package:nelo/logic/blocs/wallet/wallet_event.dart';
import 'package:nelo/screens/user/withdrawal/withdraw_screen.dart';

/// The amount field groups digits as you type, so the parse has to strip the
/// separators back out. Getting that wrong would silently misread the amount.
void main() {
  late WalletBloc wallet;

  setUp(() {
    wallet = WalletBloc()
      ..add(LoadWallet())
      ..add(const PayoutAccountChanged(kDemoPayoutAccount));
  });

  tearDown(() => wallet.close());

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(BlocProvider.value(
      value: wallet,
      child: const MaterialApp(home: WithdrawScreen()),
    ));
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

  testWidgets('shows the limits until something is wrong', (tester) async {
    await pump(tester);
    expect(find.textContaining('per withdrawal'), findsOneWidget);

    await type(tester, '100');
    expect(find.textContaining('Minimum withdrawal'), findsOneWidget);
  });

  testWidgets('rejects more than the per-transaction cap', (tester) async {
    await pump(tester);
    await type(tester, '99000');

    expect(find.textContaining('Maximum per withdrawal'), findsOneWidget);
  });

  testWidgets('rejects more than the available balance', (tester) async {
    await pump(tester);
    final available = wallet.state.availableBalance;

    await type(tester, (available + 500).toStringAsFixed(0));

    expect(find.textContaining('You only have'), findsOneWidget);
  });
}
