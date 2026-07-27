import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/widgets/delete_account_sheet.dart';

/// Deletion is irreversible and forfeits money, so nothing may run until the
/// person has explicitly consented.
void main() {
  Future<bool Function()> pump(WidgetTester tester) async {
    var deleted = false;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: DeleteAccountSheet(
          consequences: const [
            'Any pending earnings that have not cleared are forfeited.',
            'Your sync history is removed.',
          ],
          consentLabel: 'I understand this cannot be undone.',
          onConfirm: () => deleted = true,
        ),
      ),
    ));
    await tester.pump();

    return () => deleted;
  }

  testWidgets('lists the consequences', (tester) async {
    await pump(tester);

    expect(
      find.text('Any pending earnings that have not cleared are forfeited.'),
      findsOneWidget,
    );
    expect(find.text('Your sync history is removed.'), findsOneWidget);
  });

  testWidgets('delete does nothing until consent is given', (tester) async {
    final deleted = await pump(tester);

    await tester.tap(find.text('Delete my account'));
    await tester.pump();

    expect(deleted(), isFalse, reason: 'deleted without consent');
  });

  testWidgets('delete runs once consent is given', (tester) async {
    final deleted = await pump(tester);

    await tester.tap(find.byType(Checkbox));
    await tester.pump();

    await tester.tap(find.text('Delete my account'));
    await tester.pump();

    expect(deleted(), isTrue);
  });

  testWidgets('keep my account never deletes', (tester) async {
    final deleted = await pump(tester);

    // Even with consent ticked, backing out must not delete.
    await tester.tap(find.byType(Checkbox));
    await tester.pump();

    await tester.tap(find.text('Keep my account'));
    await tester.pump();

    expect(deleted(), isFalse);
  });
}
