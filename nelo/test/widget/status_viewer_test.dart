import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/screens/user/widgets/status_viewer.dart';

void main() {
  final sampleBusinesses = [
    {
      'name': 'Test Business',
      'image': '',
      'status': [
        {
          'type': 'image',
          'url': 'https://example.com/status1.png',
          'caption': 'First status update',
          'duration': 5,
        },
        {
          'type': 'image',
          'url': 'https://example.com/status2.png',
          'caption': 'Second status update',
          'duration': 5,
        },
      ],
    },
  ];

  testWidgets('renders business name, status count, and caption',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: StatusViewer(
          businessesWithStatus: sampleBusinesses,
          initialBusinessIndex: 0,
        ),
      ),
    );

    // Initial pump
    await tester.pump();

    // Verify Business Name and status count text
    expect(find.text('Test Business'), findsOneWidget);
    expect(find.text('1 of 2'), findsOneWidget);
    expect(find.text('First status update'), findsOneWidget);

    // Verify buttons are present
    expect(find.byIcon(Icons.sync), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);
  });
}
