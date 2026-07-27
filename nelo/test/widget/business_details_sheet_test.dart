import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/widgets/business_details_sheet.dart';

/// The sheet is opened with three different shapes of map — catalogue
/// entries, sync requests and business leads. A lead has no `products` key,
/// which used to throw:
///
///   type 'Null' is not a subtype of type 'List<dynamic>' in type cast
void main() {
  Future<void> pump(WidgetTester tester, Map<String, dynamic> business) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: BusinessDetailsSheet(business: business),
        ),
      ),
    ));
    await tester.pump();
  }

  testWidgets('renders a lead, which has no products key', (tester) async {
    // Exactly the shape business_home_screen passes.
    await pump(tester, const {
      'name': 'Gadget Galaxy',
      'location': 'Ikeja, Lagos',
      'category': 'Retailer',
      'mutualSyncs': 12,
      'image': 'https://example.com/a.jpg',
      'isVerified': true,
    });

    expect(tester.takeException(), isNull);
    expect(find.text('Gadget Galaxy'), findsOneWidget);
  });

  testWidgets('renders a catalogue entry with products', (tester) async {
    await pump(tester, const {
      'name': 'Emeka Fashion',
      'category': 'Clothing',
      'image': 'https://example.com/b.jpg',
      'products': ['Shirts', 'Trousers'],
      'info': 'High-quality fashion.',
      'address': '123 Main St, Lagos',
    });

    expect(tester.takeException(), isNull);
    expect(find.text('Emeka Fashion'), findsOneWidget);
  });

  testWidgets('survives an almost-empty map', (tester) async {
    await pump(tester, const {'name': 'Tech Hub'});

    expect(tester.takeException(), isNull);
    expect(find.text('Tech Hub'), findsOneWidget);
    // No image supplied — the avatar falls back to the initial.
    expect(find.text('T'), findsOneWidget);
  });

  testWidgets('hides awards when the business has none', (tester) async {
    await pump(tester, const {'name': 'No Awards Ltd', 'category': 'Test'});

    expect(find.text('Awards & Recognition'), findsNothing);
    // The previously hardcoded placeholder must not appear for anyone.
    expect(find.text('Best Local Business 2023'), findsNothing);
  });

  testWidgets('shows only the awards the data carries', (tester) async {
    await pump(tester, const {
      'name': 'Awarded Ltd',
      'category': 'Test',
      'awards': ['Best Bakery 2025'],
    });

    expect(find.text('Awards & Recognition'), findsOneWidget);
    expect(find.text('Best Bakery 2025'), findsOneWidget);
    expect(find.text('Top Service Provider 2020'), findsNothing);
  });

  testWidgets('shows both footer actions side by side', (tester) async {
    await pump(tester, const {'name': 'Home Decor Inc.', 'category': 'Home'});

    expect(find.text('View Profile'), findsOneWidget);
    expect(find.text('Sync Now'), findsOneWidget);

    // Same row: equal heights, same vertical centre, and View Profile to the
    // left of Sync Now.
    final profile = tester.getRect(find.text('View Profile'));
    final sync = tester.getRect(find.text('Sync Now'));
    expect(profile.center.dy, closeTo(sync.center.dy, 1.0));
    expect(profile.right, lessThan(sync.left));
  });

  testWidgets('View Profile is not duplicated inside the Info tab',
      (tester) async {
    await pump(tester, const {
      'name': 'Home Decor Inc.',
      'category': 'Home',
      'info': 'Beautify your home.',
    });

    // It used to live in the Info tab as well.
    expect(find.text('View Profile'), findsOneWidget);
  });

  testWidgets('survives a products value of the wrong type', (tester) async {
    await pump(tester, const {
      'name': 'Odd Data',
      'category': 'Test',
      'products': 'not a list',
    });

    expect(tester.takeException(), isNull);
    expect(find.text('Odd Data'), findsOneWidget);
  });
}
