import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/config/constants.dart';
import 'package:nelo/widgets/sync_card.dart';

/// The sync card is shared by the customer and business Syncs screens, so
/// these cover the three variants and the null-tolerance that lets either
/// side's data render.
void main() {
  const fullSync = {
    'name': 'Emeka Fashion',
    'location': 'Lagos Island',
    'category': 'Clothing',
    'mutualSyncs': 150,
    'status': 'Pending',
    'isVerified': true,
  };

  Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

  testWidgets('renders name, category and mutual syncs', (tester) async {
    await tester.pumpWidget(wrap(
      const SyncCard(sync: fullSync, variant: SyncCardVariant.accepted),
    ));

    expect(find.text('Emeka Fashion'), findsOneWidget);
    expect(find.text('CLOTHING'), findsOneWidget);
    expect(find.text('Lagos Island'), findsOneWidget);
    expect(find.text('150 mutual syncs'), findsOneWidget);
  });

  testWidgets('received variant offers accept and decline', (tester) async {
    var accepted = false;
    var dismissed = false;

    await tester.pumpWidget(wrap(SyncCard(
      sync: fullSync,
      variant: SyncCardVariant.received,
      onAccept: () => accepted = true,
      onDismiss: () => dismissed = true,
    )));

    final buttons = find.byType(IconButton);
    expect(buttons, findsNWidgets(2));

    await tester.tap(buttons.first);
    await tester.tap(buttons.last);

    expect(accepted, isTrue);
    expect(dismissed, isTrue);
  });

  testWidgets('sent variant shows a pending status badge', (tester) async {
    await tester.pumpWidget(wrap(
      const SyncCard(sync: fullSync, variant: SyncCardVariant.sent),
    ));

    expect(find.text('Pending'), findsOneWidget);
    // Cancel only — no accept action on a request you sent.
    expect(find.byType(IconButton), findsOneWidget);
  });

  testWidgets('accepted variant shows Synced and a flag control',
      (tester) async {
    var flagged = false;

    await tester.pumpWidget(wrap(SyncCard(
      sync: fullSync,
      variant: SyncCardVariant.accepted,
      onFlag: () => flagged = true,
    )));

    expect(find.text('Synced'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.flag_outlined));
    expect(flagged, isTrue);
  });

  testWidgets('discover variant offers a single sync action', (tester) async {
    var synced = false;

    await tester.pumpWidget(wrap(SyncCard(
      sync: fullSync,
      variant: SyncCardVariant.discover,
      onAccept: () => synced = true,
    )));

    // One action only — nothing to decline or cancel on a business you have
    // no relationship with yet.
    expect(find.byType(IconButton), findsOneWidget);
    expect(find.text('Pending'), findsNothing);

    await tester.tap(find.byType(IconButton));
    expect(synced, isTrue);
  });

  testWidgets('tolerates sparse data and falls back to an initial',
      (tester) async {
    await tester.pumpWidget(wrap(
      const SyncCard(
        sync: {'name': 'Tech Hub'},
        variant: SyncCardVariant.accepted,
      ),
    ));

    expect(find.text('Tech Hub'), findsOneWidget);
    expect(find.text('N/A'), findsOneWidget);
    // No invented social proof. A count that could tip somebody into handing
    // over their phone number is either real or absent.
    expect(find.textContaining('mutual syncs'), findsNothing);
    // No image supplied — the avatar falls back to the first letter.
    expect(find.text('T'), findsOneWidget);
  });
}
