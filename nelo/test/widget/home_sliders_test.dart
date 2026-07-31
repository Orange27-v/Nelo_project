import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/models/business_card.dart';
import 'package:nelo/models/home_banner.dart';
import 'package:nelo/screens/user/widgets/discover_businesses.dart';
import 'package:nelo/widgets/ads_section.dart';

/// The two carousels on the customer dashboard.
///
/// Both used to occupy a fixed strip whether or not they had anything in it,
/// which meant a brand new customer — no businesses in their categories, no
/// promotion running — was shown a blank band and a row of dots. Both now
/// collapse, and the business one is capped so the carousel does not become a
/// list in disguise.
void main() {
  BusinessCard business(int id) => BusinessCard(
        id: id,
        name: 'Business $id',
        category: 'Fashion & Apparel',
      );

  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
        MaterialApp(home: Scaffold(body: child)),
      );

  group('the business carousel', () {
    testWidgets('takes up no height when there is nothing to show',
        (tester) async {
      await pump(tester, const DiscoverBusinesses(businesses: []));

      expect(tester.getSize(find.byType(DiscoverBusinesses)).height, 0);
    });

    testWidgets('survives an empty list', (tester) async {
      // The old version rescheduled itself and took the modulus of the list
      // length, so an empty list divided by zero a few seconds after the
      // screen opened — which is exactly what a new account has.
      await pump(tester, const DiscoverBusinesses(businesses: []));

      await tester.pump(const Duration(seconds: 12));

      expect(tester.takeException(), isNull);
    });

    testWidgets('shows at most five', (tester) async {
      await pump(
        tester,
        DiscoverBusinesses(
          businesses: List.generate(12, (index) => business(index)),
        ),
      );

      final view = tester.widget<PageView>(find.byType(PageView));

      expect(view.childrenDelegate.estimatedChildCount, 5);
    });

    testWidgets('shows all of them when there are fewer than five',
        (tester) async {
      await pump(
        tester,
        DiscoverBusinesses(
          businesses: List.generate(3, (index) => business(index)),
        ),
      );

      final view = tester.widget<PageView>(find.byType(PageView));

      expect(view.childrenDelegate.estimatedChildCount, 3);
    });
  });

  group('the promotional carousel', () {
    testWidgets('takes up no height when nothing is running', (tester) async {
      await pump(tester, const AdsSection(banners: []));

      expect(tester.getSize(find.byType(AdsSection)).height, 0);
    });

    testWidgets('does not leave a timer running after it is gone',
        (tester) async {
      await pump(
        tester,
        const AdsSection(
          banners: [
            HomeBanner(id: 1, title: 'One', imagePath: '/storage/a.jpg'),
            HomeBanner(id: 2, title: 'Two', imagePath: '/storage/b.jpg'),
          ],
        ),
      );

      // The binding fails a test that ends with a timer outstanding, so this
      // asserts the cancel-on-dispose by simply tearing the tree down.
      await pump(tester, const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 20));

      expect(tester.takeException(), isNull);
    });
  });

  group('a banner image address', () {
    test('joins a rooted path onto the API host', () {
      const banner =
          HomeBanner(id: 1, title: 'One', imagePath: '/storage/banners/a.jpg');

      // The server sends a path because it cannot know the host the device
      // reached it on.
      expect(banner.imageUrl, endsWith('/storage/banners/a.jpg'));
      expect(banner.imageUrl, startsWith('http'));
      expect(banner.imageUrl, isNot(contains('/api/v1')));
    });

    test('passes an absolute URL through untouched', () {
      // So moving the artwork to a CDN needs no change here.
      const banner = HomeBanner(
        id: 1,
        title: 'One',
        imagePath: 'https://cdn.nelo.app/a.jpg',
      );

      expect(banner.imageUrl, 'https://cdn.nelo.app/a.jpg');
    });
  });
}
