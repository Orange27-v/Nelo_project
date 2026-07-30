import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/logic/blocs/business/business_bloc.dart';
import 'package:nelo/logic/blocs/notifications/notification_bloc.dart';
import 'package:nelo/screens/business/settings/business_settings_screen.dart';
import 'package:nelo/screens/business/widgets/business_app_bar_actions.dart';
import 'package:nelo/screens/user/widgets/shared_app_bar_actions.dart';
import 'package:nelo/widgets/custom_app_bar.dart';

import '../support/business_fakes.dart';
import '../support/notification_fakes.dart';

/// Every business header carries settings and the notification bell. The
/// icons are SVGs, which decode asynchronously, so these assert on the
/// tooltips instead — that also proves the icon-only buttons are labelled.
void main() {
  late FakeNotifications notifications;

  setUp(() => notifications = FakeNotifications());

  Widget wrap(Widget child) => MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => BusinessBloc(
              business: FakeBusinessRepository(),
              sessions: FakeBusinessSessions(),
            ),
          ),
          BlocProvider(
            create: (_) => NotificationBloc(notifications: notifications)
              ..add(const UnreadCountRequested()),
          ),
        ],
        child: MaterialApp(home: Scaffold(body: child)),
      );

  testWidgets('shows both actions by default', (tester) async {
    await tester.pumpWidget(wrap(const BusinessAppBarActions()));

    expect(find.byTooltip('Settings'), findsOneWidget);
    expect(find.byTooltip('Notifications'), findsOneWidget);
  });

  testWidgets('the settings screen keeps the bell but drops settings',
      (tester) async {
    await tester
        .pumpWidget(wrap(const BusinessAppBarActions(showSettings: false)));

    // A settings icon on the settings screen would open the screen you are
    // already on.
    expect(find.byTooltip('Settings'), findsNothing);
    expect(find.byTooltip('Notifications'), findsOneWidget);
  });

  testWidgets('the dot is off when nothing is waiting', (tester) async {
    notifications.unread = 0;

    await tester.pumpWidget(wrap(SharedAppBarActions(onSettingsTap: () {})));
    await tester.pump();

    expect(find.byTooltip('Notifications'), findsOneWidget);
    // The dot used to default to on, so every header carried an unread mark
    // whether or not anything was there.
    expect(_dots(tester), 0);
  });

  testWidgets('the dot appears when something is unread', (tester) async {
    notifications.unread = 3;

    await tester.pumpWidget(wrap(SharedAppBarActions(onSettingsTap: () {})));
    await tester.pump();

    expect(_dots(tester), 1);
  });

  testWidgets('tapping settings pushes a route', (tester) async {
    await tester.pumpWidget(wrap(const BusinessAppBarActions()));

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    // The business settings screen, not the customer one.
    expect(find.byType(BusinessSettingsScreen), findsOneWidget);
  });

  testWidgets('sits in a CustomAppBar without overflowing a narrow phone',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrap(
      const _AppBarHost(),
    ));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byTooltip('Settings'), findsOneWidget);
    expect(find.byTooltip('Notifications'), findsOneWidget);
  });
}

/// The unread dot is an 8x8 circle inside the bell's Stack.
int _dots(WidgetTester tester) => tester
    .widgetList<Container>(find.byType(Container))
    .where((container) {
      final decoration = container.decoration;
      final constraints = container.constraints;

      return decoration is BoxDecoration &&
          decoration.shape == BoxShape.circle &&
          constraints?.maxWidth == 8;
    })
    .length;


/// The bell inside a real app bar, so the layout is measured where it ships.
class _AppBarHost extends StatelessWidget {
  const _AppBarHost();

  @override
  Widget build(BuildContext context) => const Scaffold(
        appBar: CustomAppBar(
          title: 'Business Wallet',
          showBackButton: false,
          actions: [BusinessAppBarActions()],
        ),
      );
}
