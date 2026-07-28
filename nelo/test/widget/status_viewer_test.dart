import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/models/story.dart';
import 'package:nelo/screens/user/widgets/status_viewer.dart';

/// The viewer walks one merchant's stories in sequence, and the rail hands it
/// stories the server has already filtered by the consent boundary. It renders
/// from [Story] rather than untyped maps, so a field the API stopped sending
/// fails at parse time rather than as a silently blank caption.
void main() {
  Story story(int id, String caption) => Story(
        id: id,
        kind: 'image',
        // Signed and short-lived in production; empty here so the test never
        // reaches the network.
        mediaUrl: '',
        durationSeconds: 5,
        caption: caption,
        businessId: 7,
        businessName: 'Test Business',
      );

  final businesses = [
    [story(1, 'First status update'), story(2, 'Second status update')],
  ];

  testWidgets('renders business name, status count, and caption',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: StatusViewer(
          businesses: businesses,
          initialBusinessIndex: 0,
        ),
      ),
    );

    await tester.pump();

    expect(find.text('Test Business'), findsOneWidget);
    expect(find.text('1 of 2'), findsOneWidget);
    expect(find.text('First status update'), findsOneWidget);

    // Syncing from a story is the same commitment as syncing from Discover —
    // it opens a reward — so the action has to be on screen, not implied.
    expect(find.byIcon(Icons.sync), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);
  });
}
