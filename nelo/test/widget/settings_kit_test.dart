import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/config/theme.dart';
import 'package:nelo/widgets/settings_kit.dart';

/// Rows in a settings group must line up: every chevron at the same right
/// edge, titles on one line. Previously the title and the value shared the
/// row's free space equally, so titles wrapped and the chevron sat wherever
/// the value happened to end.
void main() {
  Future<void> pump(WidgetTester tester, List<Widget> rows) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // Default theme on purpose: AppTheme pulls Urbanist through google_fonts,
    // which cannot read AssetManifest.json under flutter test. Layout is what
    // is under test, not typography.
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: SettingsGroup(label: 'Business', children: rows),
        ),
      ),
    ));
    await tester.pump();
  }

  // Mirrors the real business settings rows, including the long value and
  // the long title that used to wrap.
  final rows = <Widget>[
    const SettingsRow(
      icon: Icons.business,
      title: 'Business name',
      value: 'Chinedu Global Ventures Limited',
      accent: kPrimaryColor,
    ),
    const SettingsRow(
      icon: Icons.tag,
      title: 'Category',
      value: 'Logistics',
      accent: kPrimaryColor,
    ),
    const SettingsRow(
      icon: Icons.schedule,
      title: 'Working hours',
      value: '9:00 AM - 5:00 PM',
      accent: kPrimaryColor,
    ),
    const SettingsRow(
      icon: Icons.verified,
      title: 'Verification badge',
      value: 'Verified',
      accent: kPrimaryColor,
    ),
    // No value at all — the chevron must still land in the same column.
    const SettingsRow(
      icon: Icons.people,
      title: 'Target audience',
      accent: kPrimaryColor,
    ),
  ];

  testWidgets('every chevron shares the same right edge', (tester) async {
    await pump(tester, rows);

    final chevrons = find.byIcon(Icons.chevron_right);
    expect(chevrons, findsNWidgets(rows.length));

    final first = tester.getRect(chevrons.first);
    for (var i = 1; i < rows.length; i++) {
      final r = tester.getRect(chevrons.at(i));
      expect(r.right, closeTo(first.right, 0.5),
          reason: 'chevron $i is not in the same column');
    }
  });

  testWidgets('titles stay on one line', (tester) async {
    await pump(tester, rows);

    // A single line at this style is ~20px; wrapping would roughly double it.
    for (final title in [
      'Business name',
      'Verification badge',
      'Target audience',
    ]) {
      final h = tester.getSize(find.text(title)).height;
      expect(h, lessThan(30), reason: '"$title" wrapped to two lines');
    }
  });

  testWidgets('a long value truncates instead of squeezing the title',
      (tester) async {
    await pump(tester, rows);

    final titleWidth = tester.getSize(find.text('Business name')).width;
    final valueWidth =
        tester.getSize(find.text('Chinedu Global Ventures Limited')).width;

    // The title gets the slack; the value is capped.
    expect(valueWidth, lessThanOrEqualTo(150.0));
    expect(titleWidth, greaterThan(0));
    expect(tester.takeException(), isNull);
  });
}
