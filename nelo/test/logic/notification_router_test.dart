import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/logic/blocs/navigation/navigation_bloc.dart';
import 'package:nelo/logic/notification_router.dart';

/// Where a tapped notification lands.
///
/// The routes are strings the server chooses, so this is matched rather than
/// parsed — and an unrecognised one has to leave somebody where they are
/// rather than throwing at them for tapping.
void main() {
  late NavigationBloc navigation;

  setUp(() => navigation = NavigationBloc());

  tearDown(() => navigation.close());

  Future<void> go(
    WidgetTester tester,
    String route, {
    bool isBusiness = false,
  }) async {
    await tester.pumpWidget(
      BlocProvider.value(
        value: navigation,
        child: MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => NotificationRouter.go(
                context,
                route: route,
                isBusiness: isBusiness,
              ),
              child: const Text('Go'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Go'));
    await tester.pump();
  }

  testWidgets('sends a customer to the tab the route names', (tester) async {
    await go(tester, '/wallet');

    expect(navigation.state.userIndex, 3);
  });

  testWidgets('matches a route with a path under it', (tester) async {
    await go(tester, '/syncs/requests');

    // The server sends specific routes; the app only has tabs, so anything
    // under /syncs goes to the syncs tab rather than nowhere.
    expect(navigation.state.userIndex, 2);
  });

  testWidgets('sends a merchant to the business tabs', (tester) async {
    await go(tester, '/business/wallet', isBusiness: true);

    expect(navigation.state.businessIndex, 3);
  });

  testWidgets('leaves an unknown route where it found things', (tester) async {
    await go(tester, '/something-a-newer-server-invented');

    // Staying put beats guessing. The inbox row is still there to read, and
    // an old app must not throw because the server learned a new word.
    expect(navigation.state.userIndex, 0);
  });

  testWidgets('does not move the other side of the account', (tester) async {
    await go(tester, '/wallet');

    expect(navigation.state.userIndex, 3);
    expect(navigation.state.businessIndex, 0);
  });
}
