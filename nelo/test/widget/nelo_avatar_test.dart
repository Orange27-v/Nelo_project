import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/widgets/nelo_avatar.dart';

/// Avatars must never throw when the image host is unreachable. The seeded
/// placeholder host returns 500s regularly, which surfaced as an unhandled
/// NetworkImageLoadException from the image resource service.
void main() {
  Future<void> pump(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
    await tester.pump();
  }

  testWidgets('falls back to the initial when there is no image',
      (tester) async {
    await pump(tester, const NeloAvatar(name: 'Pet Haven'));

    expect(find.text('P'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('falls back when the url is empty', (tester) async {
    await pump(tester, const NeloAvatar(name: 'Tech Hub', imageUrl: ''));

    expect(find.text('T'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('does not throw while a remote image is loading',
      (tester) async {
    // Nothing is served in tests, so this exercises the failure path that
    // used to bubble a NetworkImageLoadException out of the image service.
    await pump(
      tester,
      const NeloAvatar(
        name: 'Emeka Fashion',
        imageUrl: 'https://loremflickr.com/320/320/flowers,bouquet?lock=100',
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(tester.takeException(), isNull);
  });

  testWidgets('handles a blank name without crashing', (tester) async {
    await pump(tester, const NeloAvatar(name: '   '));

    expect(find.text('?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
