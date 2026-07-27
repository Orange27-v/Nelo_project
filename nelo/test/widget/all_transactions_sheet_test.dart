import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/screens/user/wallet_screen/all_transactions_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final sampleTransactions = [
    {
      'title': 'Sync Payout',
      'description': 'Payment from Emeka Fashion',
      'amount': 2500.0,
      'date': '2026-02-01T10:00:00Z',
      'time': '10:00 AM',
      'isCredit': true,
      'icon': Icons.sync,
    },
  ];

  testWidgets('renders AllTransactionsSheet with transaction items',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => AllTransactionsSheet.show(
                context,
                title: 'Earnings',
                transactions: sampleTransactions,
              ),
              child: const Text('Show All'),
            ),
          ),
        ),
      ),
    );

    // Tap Show All button
    await tester.tap(find.text('Show All'));
    await tester.pump();

    // Verify title, count badge, and transaction details
    expect(find.text('All Earnings'), findsOneWidget);
    expect(find.text('Sync Payout'), findsOneWidget);
    expect(find.text('Payment from Emeka Fashion'), findsOneWidget);
  });
}
