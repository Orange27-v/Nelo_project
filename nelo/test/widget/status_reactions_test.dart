import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/screens/user/widgets/status_reactions.dart';

/// The reaction rail sits over the story image, so taps must register on the
/// right chip and the counters must move independently.
void main() {
  Future<List<int> Function()> pump(
    WidgetTester tester, {
    List<StatusReaction>? reactions,
  }) async {
    var current = reactions ?? List.of(kDefaultStatusReactions);
    late StateSetter setState;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(builder: (context, setter) {
          setState = setter;
          return StatusReactionRail(
            reactions: current,
            onReact: (i) => setState(() {
              current = List.of(current)
                ..[i] = current[i].copyWith(count: current[i].count + 1);
            }),
            onAddEmoji: () {},
          );
        }),
      ),
    ));
    await tester.pump();

    return () => current.map((r) => r.count).toList();
  }

  testWidgets('starts with six reactions, all at zero', (tester) async {
    final counts = await pump(tester);

    expect(kDefaultStatusReactions.length, 6);
    expect(counts(), everyElement(0));

    for (final r in kDefaultStatusReactions) {
      expect(find.text(r.emoji), findsOneWidget);
    }
  });

  testWidgets('covers good, very good, best and sad', (tester) async {
    await pump(tester);

    final labels =
        kDefaultStatusReactions.map((r) => r.label).whereType<String>();
    expect(labels, containsAll(['Good', 'Very good', 'Best', 'Sad']));
  });

  testWidgets('tapping a reaction increments only that counter',
      (tester) async {
    final counts = await pump(tester);

    // '🔥' is Best, index 2.
    await tester.tap(find.text('🔥'));
    await tester.pump();

    expect(counts()[2], 1);
    expect(counts()[0], 0, reason: 'a sibling counter moved');

    await tester.tap(find.text('🔥'));
    await tester.pump();
    expect(counts()[2], 2);
  });

  testWidgets('a custom emoji joins the rail with its own counter',
      (tester) async {
    final counts = await pump(tester, reactions: [
      ...kDefaultStatusReactions,
      const StatusReaction(emoji: '🎉', count: 1),
    ]);

    expect(find.text('🎉'), findsOneWidget);
    expect(counts().length, 7);
    expect(counts().last, 1);

    await tester.tap(find.text('🎉'));
    await tester.pump();
    expect(counts().last, 2);
  });

  testWidgets('the add button is present for picking any emoji',
      (tester) async {
    await pump(tester);
    expect(find.byIcon(Icons.add_reaction_outlined), findsOneWidget);
  });
}
