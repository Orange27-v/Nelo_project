import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/config/constants.dart';
import 'package:nelo/data/repositories/business_repository.dart';
import 'package:nelo/logic/blocs/business/business_home_bloc.dart';
import 'package:nelo/logic/blocs/navigation/navigation_bloc.dart';
import 'package:nelo/logic/blocs/notifications/notification_bloc.dart';
import 'package:nelo/screens/business/home/business_home_screen.dart';
import 'package:nelo/screens/business/widgets/business_app_bar.dart';
import 'package:nelo/screens/business/widgets/business_summary_card.dart';
import 'package:nelo/screens/user/widgets/app_bar.dart';
import 'package:nelo/screens/user/widgets/home_screen.dart';
import 'package:nelo/data/repositories/discovery_repository.dart';
import 'package:nelo/logic/blocs/home/home_bloc.dart';
import 'package:nelo/models/business_card.dart';
import 'package:nelo/models/customer_home.dart';
import 'package:nelo/models/home_banner.dart';
import 'package:nelo/models/story.dart';
import 'package:nelo/widgets/balance_card.dart';
import 'package:nelo/widgets/custom_app_bar.dart';

import '../support/notification_fakes.dart';
import '../support/session_fakes.dart';
import '../support/update_fakes.dart';

/// Header icons must line up with the screen's content margin.
///
/// Both header icons drifted off it for the same reason: an IconButton keeps
/// a 48 tap target whatever its padding says, so a 16 glyph sits centred
/// inside 48. Getting that wrong put the back chevron outside the margin and
/// the bell well inside it, and left the unread dot floating off the bell
/// towards the screen corner.
void main() {
  /// iPhone 16 Pro, the device the misalignment was spotted on.
  const screen = Size(402, 874);

  /// Where cards, lists and sheets sit.
  const margin = 16.0;

  /// Where the back chevron sits — just inside the content margin, so it does
  /// not read as flush against the screen edge.
  const chevronEdge = margin + kHeaderIconInset;

  /// Where the settings and bell glyphs sit: further in again, because two
  /// glyphs and a badge read heavier than one chevron.
  const actionEdge = margin + kHeaderActionInset;

  /// Vertical centre of a header's icons, which is the centre of the bar an
  /// AppBar gives them.
  const iconCentre = kToolbarHeight / 2;

  /// The margins the app is laid out on have to be the ones these tests
  /// measure against, or they pass while the screens drift.
  test('the tests measure the margins the app is built on', () {
    expect(margin, kScreenPadding);
    expect(chevronEdge, kHeaderIconEdge);
    expect(actionEdge, kHeaderActionEdge);
    expect(actionEdge - chevronEdge, 3);
  });

  setUp(() => TestWidgetsFlutterBinding.ensureInitialized());

  Future<void> pumpHeader(WidgetTester tester) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _withNotifications(
        const Scaffold(
          appBar: CustomAppBar(
            title: 'Wallet',
            showBackButton: true,
            showDefaultActions: true,
          ),
          body: SizedBox.shrink(),
        ),
      ),
    );
    await tester.pump();
    // Let the seeded unread count land, so the dot renders.
    await tester.pump();
  }

  Finder glyphIn(String tooltip) => find.descendant(
        of: find.byTooltip(tooltip),
        matching: find.byType(SvgPicture),
      );

  testWidgets('the back chevron sits just inside the margin', (tester) async {
    await pumpHeader(tester);

    final chevron = find.byIcon(Icons.arrow_back_ios);
    expect(chevron, findsOneWidget);

    expect(tester.getTopLeft(chevron).dx, chevronEdge,
        reason: 'a narrower leading slot pulls the chevron outside the frame');
  });

  testWidgets('the notification bell ends just inside the margin',
      (tester) async {
    await pumpHeader(tester);

    final bell = glyphIn('Notifications');
    expect(bell, findsOneWidget);

    expect(tester.getTopRight(bell).dx, screen.width - actionEdge,
        reason: 'trailing padding on top of the tap target pushes the bell '
            'too far inside the frame');
  });

  testWidgets('both icons keep a 48 tap target', (tester) async {
    await pumpHeader(tester);

    for (final tooltip in ['Notifications', 'Settings']) {
      final button = find.byTooltip(tooltip);
      final size = tester.getSize(button);
      expect(size.width, greaterThanOrEqualTo(48),
          reason: '$tooltip must stay tappable');
      expect(size.height, greaterThanOrEqualTo(48));
    }
  });

  testWidgets('the icons sit on the same line as every other header',
      (tester) async {
    await pumpHeader(tester);

    for (final tooltip in ['Notifications', 'Settings']) {
      expect(tester.getRect(glyphIn(tooltip)).center.dy, iconCentre,
          reason: '$tooltip is the line the dashboard headers are held to');
    }
    expect(tester.getRect(find.byIcon(Icons.arrow_back_ios)).center.dy,
        iconCentre);
  });

  testWidgets('the unread dot sits on the bell, not out in the corner',
      (tester) async {
    await pumpHeader(tester);

    final bell = tester.getRect(glyphIn('Notifications'));
    final dot = tester.getRect(find.byWidgetPredicate((widget) {
      if (widget is! Container) return false;
      final decoration = widget.decoration;
      return decoration is BoxDecoration &&
          decoration.color == const Color(0xFFFF4B4B);
    }));

    expect(dot.overlaps(bell.inflate(2)), isTrue,
        reason: 'the badge belongs on the bell it refers to');
    expect(dot.right, lessThanOrEqualTo(screen.width - margin),
        reason: 'and must not poke past the content margin');
  });

  testWidgets('a header without a back button still respects the margin',
      (tester) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _withNotifications(
        const Scaffold(
          appBar: CustomAppBar(title: 'Wallet', showDefaultActions: true),
          body: SizedBox.shrink(),
        ),
      ),
    );
    await tester.pump();

    expect(tester.getTopLeft(find.text('Wallet')).dx, margin);
    expect(tester.getTopRight(glyphIn('Notifications')).dx,
        screen.width - actionEdge);
  });

  // The two dashboards are the only screens whose header is not a CustomAppBar
  // — the customer's is an AppBar title, the business one scrolls with the
  // page — and both used to pad their trailing side on top of the tap target,
  // leaving the settings and bell icons 16 further in than on every screen
  // reached from them.
  group('the dashboard headers', () {
    Future<void> pumpUserHome(WidgetTester tester) async {
      tester.view.physicalSize = screen;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: MultiBlocProvider(
            providers: [
              // The header greets whoever is signed in, so the session has to
              // be real here or it cannot render at all.
              BlocProvider(create: (_) => signedInApp(customerSession)),

              // The update gate wraps the whole app; without this the screen
              // being measured is replaced by it.
              BlocProvider(create: (_) => currentBuildBloc()),

              // The home screen is server-driven now, so it needs a bloc with
              // something in it — otherwise it renders a spinner and there is
              // no header or card to measure.
              BlocProvider(
                create: (_) => HomeBloc(discovery: _StubDiscovery())
                  ..add(const HomeRequested()),
              ),
              BlocProvider(
                create: (_) => NotificationBloc(
                  notifications: FakeNotifications(unread: 1),
                )..add(const UnreadCountRequested()),
              ),
            ],
            child: const HomeScreen(),
          ),
        ),
      );

      // Let the (immediate) stub responses land.
      await tester.pump();
      await tester.pump();
    }

    /// The home body carries a carousel that reschedules itself forever and
    /// several faked network delays. None of them move the header, but the
    /// binding fails a test that ends with a timer outstanding, so the tree is
    /// torn down and the clock run past the last one.
    Future<void> drainHomeTimers(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 10));
    }

    Future<void> pumpBusinessHome(WidgetTester tester) async {
      tester.view.physicalSize = screen;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => signedInApp(businessSession)),
              BlocProvider(create: (_) => currentBuildBloc()),

              // The dashboard is server-driven now, so it needs a loaded bloc
              // — otherwise it renders a spinner and there is no header to
              // measure.
              BlocProvider(
                create: (_) => BusinessHomeBloc(business: _StubBusiness())
                  ..add(const BusinessHomeRequested()),
              ),
              BlocProvider(create: (_) => NavigationBloc()),
              BlocProvider(
                create: (_) => NotificationBloc(
                  notifications: FakeNotifications(unread: 1),
                )..add(const UnreadCountRequested()),
              ),
            ],
            child: const BusinessHomeScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump();
    }

    /// Leading edge of a header's identity block: the avatar and name that
    /// take the place of a title.
    double identityEdge(WidgetTester tester, Type header) => tester
        .getTopLeft(
          find.descendant(of: find.byType(header), matching: find.byType(Row)).first,
        )
        .dx;

    testWidgets('the customer header ends where every other header does',
        (tester) async {
      await pumpUserHome(tester);

      expect(tester.getTopRight(glyphIn('Notifications')).dx,
          screen.width - actionEdge,
          reason: 'AppBar reserves titleSpacing on the trailing side too, so '
              'a header used as a title has to opt out of it');
      expect(tester.getRect(glyphIn('Notifications')).center.dy, iconCentre,
          reason: 'a taller toolbar drops the icons below where they sit on '
              'every screen reached from here');

      await drainHomeTimers(tester);
    });

    testWidgets('the customer header lines up with the card below it',
        (tester) async {
      await pumpUserHome(tester);

      expect(identityEdge(tester, DashboardAppBar), margin);
      expect(tester.getTopLeft(find.byType(BalanceCard)).dx, margin);

      await drainHomeTimers(tester);
    });

    testWidgets('the business header ends where every other header does',
        (tester) async {
      await pumpBusinessHome(tester);

      expect(tester.getTopRight(glyphIn('Notifications')).dx,
          screen.width - actionEdge,
          reason: 'the header scrolls with the page, so the page has to keep '
              'its horizontal margin off the scroll view and let the header '
              'run full width');
      expect(tester.getRect(glyphIn('Notifications')).center.dy, iconCentre,
          reason: 'a scrolling header has to reproduce the height an AppBar '
              'would have given it');
    });

    testWidgets('the business header lines up with the card below it',
        (tester) async {
      await pumpBusinessHome(tester);

      expect(identityEdge(tester, BusinessAppBar), margin);
      expect(tester.getTopLeft(find.byType(BusinessSummaryCard)).dx, margin);
    });
  });
}

/// Answers the home screen's four calls immediately, so the widgets under
/// test are the real ones rather than a loading spinner.
class _StubDiscovery implements DiscoveryRepository {
  @override
  Future<CustomerHome> home() async => CustomerHome.fromJson(const {
        'wallet': {
          'available_kobo': 1845000,
          'pending_kobo': 2500,
          'can_withdraw': true,
        },
        'summary': {
          'active_connections': 3,
          'pending_rewards': 1,
          'requests_awaiting_you': 2,
          'reward_kobo': 2500,
          'clearance_days': 5,
        },
        'activity': <Map<String, dynamic>>[],
      });

  @override
  Future<List<BusinessCard>> discover({
    String? search,
    String? state,
    List<String>? interests,
    int page = 1,
  }) async =>
      const [];

  @override
  Future<List<Story>> stories({int page = 1}) async => const [];

  // No promotion running. The header is what these tests measure, and an
  // empty carousel is the state that leaves the least between it and the card
  // below.
  @override
  Future<List<HomeBanner>> banners() async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}

/// Enough of the merchant dashboard payload for the header to render.
class _StubBusiness implements BusinessRepository {
  @override
  Future<Map<String, dynamic>> homeRaw() async => const {
        'wallet': {
          'available_kobo': 100000,
          'held_kobo': 3600,
          'sync_price_kobo': 3600,
          'syncs_affordable': 27,
        },
        'summary': {
          'synced_customers': 4,
          'requests_awaiting_you': 1,
          'requests_you_sent': 2,
          'acceptance_rate': 67,
          'live_stories': 0,
        },
        'recent': <Map<String, dynamic>>[],
      };

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}

/// Every header carries the notification bell, and the bell reads its unread
/// dot from the real bloc — so even a bare CustomAppBar needs one above it.
///
/// Seeded with something unread, because these tests measure where the dot
/// lands and there is nothing to measure when the inbox is empty.
Widget _withNotifications(Widget child) => BlocProvider(
      create: (_) => NotificationBloc(notifications: FakeNotifications(unread: 1))
        ..add(const UnreadCountRequested()),
      child: MaterialApp(home: child),
    );
