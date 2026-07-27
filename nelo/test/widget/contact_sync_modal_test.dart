import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/widgets/contact_sync_modal.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final sampleBusiness = {
    'name': 'Test Fashion Store',
    'category': 'Clothing',
  };

  testWidgets('renders ContactSyncModal with initial loading text',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              // No reward here: this covers rendering only, and there is no
              // WalletBloc above this widget to open one against.
              onPressed: () => ContactSyncModal.show(context, sampleBusiness,
                  opensReward: false),
              child: const Text('Sync'),
            ),
          ),
        ),
      ),
    );

    // Tap sync button
    await tester.tap(find.text('Sync'));
    await tester.pump();

    // Verify modal appears with business title
    expect(find.text('Syncing Test Fashion Store'), findsOneWidget);
  });
}
