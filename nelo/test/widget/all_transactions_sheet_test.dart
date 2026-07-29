import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/screens/user/wallet_screen/all_transactions_sheet.dart';

import '../support/wallet_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final entries = [
    fakeEntry(id: 1, type: 'reward_cleared', kobo: 2500),
    fakeEntry(id: 2, type: 'payout', isCredit: false, kobo: 500000),
  ];

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => AllTransactionsSheet.show(
                context,
                title: 'Earnings',
                transactions: entries,
              ),
              child: const Text('Show all'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show all'));
    await tester.pumpAndSettle();
  }

  testWidgets('renders the ledger in the customer\'s own words',
      (tester) async {
    await open(tester);

    expect(find.text('Earnings'), findsOneWidget);
    // The ledger's vocabulary is for the ledger; "Reward cleared" is what
    // actually happened to the person reading it.
    expect(find.text('Reward cleared'), findsOneWidget);
    expect(find.text('Withdrawal'), findsOneWidget);
    expect(find.text('+₦25'), findsOneWidget);
  });

  testWidgets('filters without going back to the server', (tester) async {
    await open(tester);

    await tester.enterText(find.byType(TextField), 'withdraw');
    await tester.pumpAndSettle();

    expect(find.text('Withdrawal'), findsOneWidget);
    expect(find.text('Reward cleared'), findsNothing);
  });
}
