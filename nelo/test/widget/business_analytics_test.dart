import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/logic/blocs/business/business_bloc.dart';
import 'package:nelo/screens/business/analytics/business_analytics_screen.dart';

/// The stat tiles overflowed by 0.7px because an aspect-ratio grid derived
/// their height from the available width. These pump the whole screen at a
/// few sizes and text scales and fail on any RenderFlex overflow.
void main() {
  Future<void> pump(
    WidgetTester tester, {
    Size size = const Size(393, 852),
    double textScale = 1.0,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(BlocProvider(
      create: (_) => BusinessBloc(),
      child: MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: const BusinessAnalyticsScreen(),
        ),
      ),
    ));
    // Once for the widget, once for the insights the screen asks for.
    await tester.pump();
    await tester.pump();
  }

  testWidgets('lays out without overflow on a normal phone', (tester) async {
    await pump(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('lays out without overflow on a narrow phone', (tester) async {
    await pump(tester, size: const Size(320, 568));
    expect(tester.takeException(), isNull);
  });

  testWidgets('survives a larger system text scale', (tester) async {
    await pump(tester, textScale: 1.3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows the headline metrics and every breakdown',
      (tester) async {
    // Tall viewport so the lazy ListView builds every section at once.
    await pump(tester, size: const Size(393, 3000));

    for (final label in ['Reach', 'Syncs', 'Accepted', 'Spent']) {
      expect(find.text(label), findsWidgets, reason: '$label tile missing');
    }

    expect(find.text('REEL PERFORMANCE'), findsOneWidget);
    expect(find.text('WHERE YOUR SYNCS COME FROM'), findsOneWidget);
    expect(find.text('WHAT THEY ARE INTERESTED IN'), findsOneWidget);
    expect(find.text('WHEN THEY SYNC'), findsOneWidget);
    expect(find.text('WHO THEY ARE'), findsOneWidget);
  });

  testWidgets('gender segments are all directly labelled', (tester) async {
    await pump(tester, size: const Size(393, 3000));

    // Identity is never colour alone: swatch plus label plus value.
    for (final label in ['Female', 'Male', 'Undisclosed']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('58%'), findsOneWidget);
  });

  testWidgets('switching the period reloads the figures', (tester) async {
    await pump(tester, size: const Size(393, 3000));

    // 30 days is the default window.
    expect(find.text('340'), findsWidgets, reason: '30-day sync count missing');

    await tester.tap(find.text('7 days'));
    await tester.pump();
    await tester.pump();

    // A quarter of the window, so a quarter of the syncs - the screen is
    // reading state, not a const list.
    expect(find.text('340'), findsNothing,
        reason: 'the 30-day figure survived a period change');
    expect(find.text('79'), findsWidgets, reason: '7-day sync count missing');

    await tester.tap(find.text('90 days'));
    await tester.pump();
    await tester.pump();
    expect(find.text('1020'), findsWidgets, reason: '90-day sync count missing');
  });
}
