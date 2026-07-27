import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/screens/auth/shared/otp_input.dart';

/// The boxes must be exactly 1:1 and must fit without overflowing, including
/// on the narrowest phones — going from 4 boxes to 5 is what put that at risk.
void main() {
  Future<void> pumpAt(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: OtpInput(onChanged: (_) {}),
        ),
      ),
    ));
    await tester.pump();
  }

  testWidgets('renders five boxes', (tester) async {
    await pumpAt(tester, const Size(393, 852)); // iPhone 16 Pro
    expect(find.byType(TextFormField), findsNWidgets(5));
  });

  testWidgets('every box is a perfect square', (tester) async {
    await pumpAt(tester, const Size(393, 852));

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(5));

    for (var i = 0; i < 5; i++) {
      final size = tester.getSize(fields.at(i));
      expect(size.width, size.height,
          reason: 'box $i is ${size.width}x${size.height}, must be 1:1');
    }
  });

  testWidgets('fits a narrow screen without overflowing', (tester) async {
    await pumpAt(tester, const Size(320, 568)); // iPhone SE (1st gen)

    // A RenderFlex overflow would be recorded as an exception here.
    expect(tester.takeException(), isNull);
    expect(find.byType(TextFormField), findsNWidgets(5));
  });

  testWidgets('filling the last box submits once', (tester) async {
    var completed = 0;

    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: OtpInput(onChanged: (_) {}, onCompleted: () => completed++),
      ),
    ));
    await tester.pump();

    final boxes = find.byType(TextFormField);
    for (var i = 0; i < 4; i++) {
      await tester.enterText(boxes.at(i), '1');
      await tester.pump();
    }
    expect(completed, 0, reason: 'submitted before the code was complete');

    await tester.enterText(boxes.at(4), '1');
    await tester.pump();
    expect(completed, 1, reason: 'last box should submit');

    // Correcting an earlier digit must not fire again.
    await tester.enterText(boxes.at(1), '2');
    await tester.pump();
    expect(completed, 1, reason: 'editing an earlier box re-submitted');
  });

  testWidgets('accepts a custom length', (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: OtpInput(onChanged: (_) {}, length: 4)),
    ));
    await tester.pump();

    expect(find.byType(TextFormField), findsNWidgets(4));
  });
}
