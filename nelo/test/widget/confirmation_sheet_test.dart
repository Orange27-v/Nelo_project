import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/widgets/app_bottom_sheet.dart';
import 'package:nelo/widgets/confirmation_sheet.dart';

/// ConfirmationSheet dismisses itself before invoking onConfirm. Callers that
/// also popped removed the route *underneath* the sheet — on a tab screen
/// that is the app's only route, so the Navigator history emptied and the
/// app went blank with:
///
///   'package:flutter/src/widgets/navigator.dart': Failed assertion:
///   '_history.isNotEmpty': is not true.
void main() {
  testWidgets('dismisses itself and leaves the page behind intact',
      (tester) async {
    var confirmed = false;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => AppBottomSheet.show(
              context: context,
              child: ConfirmationSheet(
                title: 'Cancel Request',
                message: 'Are you sure?',
                confirmButtonText: 'Yes, Cancel',
                // A correct caller does NOT pop here.
                onConfirm: () => confirmed = true,
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Are you sure?'), findsOneWidget);

    await tester.tap(find.text('Yes, Cancel'));
    await tester.pumpAndSettle();

    expect(confirmed, isTrue);
    // The sheet is gone...
    expect(find.text('Are you sure?'), findsNothing);
    // ...and the page under it is still there, not a blank screen.
    expect(find.text('open'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cancel button also leaves the page intact', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => AppBottomSheet.show(
              context: context,
              child: ConfirmationSheet(
                title: 'Cancel Request',
                message: 'Are you sure?',
                confirmButtonText: 'Yes, Cancel',
                onConfirm: () {},
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('open'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
