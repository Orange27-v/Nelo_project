import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/screens/user/widgets/bottom_navigation.dart';

/// Customer bottom navigation.
///
/// Asserts the five Nelo tabs. The previous version of this test asserted
/// fintech-template labels (Savings / Scan / Cards / Account) that the widget
/// no longer renders, so it had been failing independently of the nav itself.
void main() {
  Widget wrap(int currentIndex, ValueChanged<int> onItemTapped) {
    return MaterialApp(
      home: Scaffold(
        bottomNavigationBar: BottomNavigation(
          currentIndex: currentIndex,
          onItemTapped: onItemTapped,
        ),
      ),
    );
  }

  testWidgets('renders the five customer tabs', (tester) async {
    await tester.pumpWidget(wrap(0, (_) {}));

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Discover'), findsOneWidget);
    expect(find.text('Syncs'), findsOneWidget);
    expect(find.text('Wallet'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });

  testWidgets('reports the tapped tab index', (tester) async {
    int? tapped;
    await tester.pumpWidget(wrap(0, (index) => tapped = index));

    await tester.tap(find.text('Wallet'));
    await tester.pump();

    expect(tapped, 3);
  });

  testWidgets('active tab is emphasised', (tester) async {
    await tester.pumpWidget(wrap(2, (_) {}));

    final active = tester.widget<Text>(find.text('Syncs'));
    final inactive = tester.widget<Text>(find.text('Home'));

    expect(active.style?.fontWeight, FontWeight.w600);
    expect(inactive.style?.fontWeight, isNot(FontWeight.w600));
  });
}
