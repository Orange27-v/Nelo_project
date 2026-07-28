import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/widgets/app_toast.dart';

/// The toast replaced a Scaffold-bound snackbar, so what matters is that it
/// still appears, still goes away on its own, and never stacks up.
void main() {
  Future<void> pumpHost(
    WidgetTester tester, {
    required void Function(BuildContext context) onTap,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => onTap(context),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('the message appears over the screen', (tester) async {
    await pumpHost(
      tester,
      onTap: (context) => AppToast.show(context, message: 'Saved'),
    );

    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();

    expect(find.text('Saved'), findsOneWidget);

    await tester.pumpAndSettle(const Duration(seconds: 4));
  });

  testWidgets('it leaves on its own', (tester) async {
    await pumpHost(
      tester,
      onTap: (context) => AppToast.show(
        context,
        message: 'Saved',
        duration: const Duration(seconds: 1),
      ),
    );

    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsOneWidget);

    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text('Saved'), findsNothing,
        reason: 'a toast nobody dismisses has to take itself down');
  });

  testWidgets('a second message replaces the first', (tester) async {
    var count = 0;
    await pumpHost(
      tester,
      onTap: (context) => AppToast.show(
        context,
        message: 'Message ${++count}',
        type: ToastType.error,
      ),
    );

    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();

    expect(find.text('Message 1'), findsNothing,
        reason: 'toasts replace each other rather than piling up');
    expect(find.text('Message 2'), findsOneWidget);

    await tester.pumpAndSettle(const Duration(seconds: 4));
  });

  testWidgets('tapping it dismisses it early', (tester) async {
    await pumpHost(
      tester,
      onTap: (context) => AppToast.show(context, message: 'Saved'),
    );

    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();

    expect(find.text('Saved'), findsNothing);
  });

  testWidgets('it survives the route that asked for it being popped',
      (tester) async {
    await pumpHost(
      tester,
      onTap: (context) => showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          content: ElevatedButton(
            onPressed: () {
              // What a sheet that reports the result of its own action does:
              // reach the overlay first, because the context is gone by the
              // time the message goes up.
              final overlay = Overlay.of(dialogContext, rootOverlay: true);
              Navigator.of(dialogContext).pop();
              AppToast.showIn(overlay, message: 'Synced');
            },
            child: const Text('sync'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('sync'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Synced'), findsOneWidget);

    await tester.pumpAndSettle(const Duration(seconds: 4));
  });
}
