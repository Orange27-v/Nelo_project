import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/models/app_update.dart';
import 'package:nelo/screens/shared/update_required_screen.dart';
import 'package:nelo/widgets/update_available_card.dart';

/// The two faces of an out-of-date build.
///
/// The gate has to be a dead end — no close, no back, nothing to tap past. The
/// card has to be the opposite, because somebody who is not blocked is being
/// asked rather than told.
void main() {
  Future<void> pump(WidgetTester tester, Widget child) =>
      tester.pumpWidget(MaterialApp(home: child));

  group('the required gate', () {
    testWidgets('offers nothing to dismiss it with', (tester) async {
      await pump(
        tester,
        const UpdateRequiredScreen(
          update: AppUpdate(
            minBuild: 10,
            storeUrl: 'https://play.google.com/store/apps/details?id=ng.nelo.app',
          ),
        ),
      );

      // No close glyph, no "not now", no way out. The only control on the
      // screen is the one that fixes the problem.
      expect(find.byIcon(Icons.close), findsNothing);
      expect(find.text('Not now'), findsNothing);
      expect(find.text('Skip'), findsNothing);
      expect(find.text('Continue'), findsNothing);
      expect(find.byType(BackButton), findsNothing);
    });

    testWidgets('refuses the system back gesture', (tester) async {
      await pump(
        tester,
        const UpdateRequiredScreen(update: AppUpdate(minBuild: 10)),
      );

      // Matched by predicate rather than by type: an unparameterised PopScope
      // infers as PopScope<dynamic>, and a test that named the wrong type
      // argument would pass by finding nothing.
      expect(
        find.byWidgetPredicate((w) => w is PopScope && w.canPop == false),
        findsOneWidget,
      );
    });

    testWidgets('renders without a button when there is no store link',
        (tester) async {
      // iOS today. A button that goes nowhere is worse than no button.
      await pump(
        tester,
        const UpdateRequiredScreen(update: AppUpdate(minBuild: 10)),
      );

      expect(find.text('Open the store'), findsNothing);
      expect(find.textContaining('wherever you installed'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('will not offer a link that is not a store', (tester) async {
      // The server validates this on write. If a row ever gets past that, the
      // gate still refuses to put it under somebody's thumb.
      await pump(
        tester,
        const UpdateRequiredScreen(
          update: AppUpdate(
            minBuild: 10,
            storeUrl: 'https://nelo-update.example.com/app.apk',
          ),
        ),
      );

      expect(find.text('Open the store'), findsNothing);
    });

    testWidgets('prefers the wording an admin wrote', (tester) async {
      await pump(
        tester,
        const UpdateRequiredScreen(
          update: AppUpdate(
            minBuild: 10,
            title: 'Nelo has moved on',
            message: 'This build cannot read the new withdrawal rules.',
          ),
        ),
      );

      expect(find.text('Nelo has moved on'), findsOneWidget);
      expect(
        find.text('This build cannot read the new withdrawal rules.'),
        findsOneWidget,
      );
    });
  });

  group('the optional card', () {
    testWidgets('can be closed', (tester) async {
      var dismissed = false;

      await pump(
        tester,
        Scaffold(
          body: UpdateAvailableCard(
            update: const AppUpdate(minBuild: 1, latestVersion: '1.4.0'),
            onDismiss: () => dismissed = true,
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.close));

      expect(dismissed, isTrue);
    });

    testWidgets('names the version somebody would be getting', (tester) async {
      await pump(
        tester,
        Scaffold(
          body: UpdateAvailableCard(
            update: const AppUpdate(latestVersion: '1.4.0'),
            onDismiss: () {},
          ),
        ),
      );

      expect(find.text('Nelo 1.4.0 is ready.'), findsOneWidget);
    });

    testWidgets('still reads sensibly with no version name', (tester) async {
      await pump(
        tester,
        Scaffold(
          body: UpdateAvailableCard(
            update: const AppUpdate(),
            onDismiss: () {},
          ),
        ),
      );

      expect(find.text('A new version of Nelo is ready.'), findsOneWidget);
    });
  });
}
