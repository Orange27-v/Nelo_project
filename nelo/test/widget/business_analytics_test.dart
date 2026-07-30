import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/logic/blocs/business/business_bloc.dart';
import 'package:nelo/logic/blocs/notifications/notification_bloc.dart';
import 'package:nelo/models/insights.dart';
import 'package:nelo/screens/business/analytics/business_analytics_screen.dart';

import '../support/business_fakes.dart';
import '../support/notification_fakes.dart';

/// The stat tiles overflowed by 0.7px because an aspect-ratio grid derived
/// their height from the available width. These pump the whole screen at a few
/// sizes and text scales and fail on any RenderFlex overflow.
///
/// They also pin down what changed when the figures stopped being generated on
/// the device: a period change now refetches, so the numbers come from the
/// server rather than from a baseline scaled by the window length.
void main() {
  late FakeBusinessRepository business;

  setUp(() {
    business = FakeBusinessRepository()..insights_ = sampleInsights();
  });

  Future<void> pump(
    WidgetTester tester, {
    Size size = const Size(393, 852),
    double textScale = 1.0,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => BusinessBloc(
            business: business,
            sessions: FakeBusinessSessions(),
          ),
        ),
        // The header's bell reads its unread dot from here.
        BlocProvider(
          create: (_) => NotificationBloc(notifications: FakeNotifications()),
        ),
      ],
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

    expect(find.text('STORY PERFORMANCE'), findsOneWidget);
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
  });

  testWidgets('a period change refetches instead of rescaling',
      (tester) async {
    business.byPeriod = {
      30: sampleInsights(syncs: 340),
      7: sampleInsights(periodDays: 7, syncs: 79),
    };

    await pump(tester, size: const Size(393, 3000));

    expect(find.text('340'), findsWidgets, reason: '30-day sync count missing');

    await tester.tap(find.text('7 days'));
    await tester.pump();
    await tester.pump();

    // Seven days is not thirty days divided by four. The screen asks the
    // server for the window it is showing.
    expect(business.askedFor, 7);
    expect(find.text('340'), findsNothing,
        reason: 'the 30-day figure survived a period change');
    expect(find.text('79'), findsWidgets, reason: '7-day sync count missing');
  });

  testWidgets('says so plainly when there is nothing in the window',
      (tester) async {
    business.insights_ = BusinessInsights.empty;

    await pump(tester);

    // A page of zeroed axes looks like a broken screen, and inventing figures
    // to fill it would be worse.
    expect(find.text('No activity in this window'), findsOneWidget);
  });
}
