import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/logic/blocs/business/business_bloc.dart';
import 'package:nelo/screens/business/settings/business_settings_screen.dart';
import 'package:nelo/screens/business/widgets/business_app_bar_actions.dart';
import 'package:nelo/screens/user/widgets/shared_app_bar_actions.dart';
import 'package:nelo/widgets/custom_app_bar.dart';

/// Every business header carries settings and the notification bell. The
/// icons are SVGs, which decode asynchronously, so these assert on the
/// tooltips instead — that also proves the icon-only buttons are labelled.
void main() {
  Widget wrap(Widget child) => BlocProvider(
        create: (_) => BusinessBloc(),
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

  testWidgets('the unread dot can be turned off', (tester) async {
    await tester.pumpWidget(wrap(
      SharedAppBarActions(onSettingsTap: () {}, hasUnread: false),
    ));

    expect(find.byTooltip('Notifications'), findsOneWidget);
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

    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        appBar: CustomAppBar(
          title: 'Business Wallet',
          showBackButton: false,
          actions: [BusinessAppBarActions()],
        ),
      ),
    ));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byTooltip('Settings'), findsOneWidget);
    expect(find.byTooltip('Notifications'), findsOneWidget);
  });
}
