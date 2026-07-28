import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/config/constants.dart';
import 'package:nelo/logic/blocs/leads/leads_bloc.dart';
import 'package:nelo/logic/blocs/wallet/wallet_bloc.dart';
import 'package:nelo/screens/business/home/business_home_screen.dart';
import 'package:nelo/screens/business/widgets/business_app_bar.dart';
import 'package:nelo/screens/business/widgets/business_summary_card.dart';
import 'package:nelo/screens/user/widgets/app_bar.dart';
import 'package:nelo/screens/user/widgets/home_screen.dart';
import 'package:nelo/widgets/balance_card.dart';
import 'package:nelo/widgets/custom_app_bar.dart';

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
      const MaterialApp(
        home: Scaffold(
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
      const MaterialApp(
        home: Scaffold(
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
          home: BlocProvider(
            create: (_) => WalletBloc(),
            child: const HomeScreen(),
          ),
        ),
      );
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
          home: BlocProvider(
            create: (_) => LeadsBloc(),
            child: const BusinessHomeScreen(),
          ),
        ),
      );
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
