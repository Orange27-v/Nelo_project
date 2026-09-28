import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/data/repositories/discovery_repository.dart';
import 'package:nelo/models/business_card.dart';
import 'package:nelo/models/customer_home.dart';
import 'package:nelo/models/home_banner.dart';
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
    // The viewer reports watch time now — that is what a story view is paid
    // against — so it needs the repository even when nothing is watched.
    await tester.pumpWidget(
      RepositoryProvider<DiscoveryRepository>.value(
        value: _StubDiscovery(),
        child: MaterialApp(
          home: StatusViewer(
            businesses: businesses,
            initialBusinessIndex: 0,
          ),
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

/// Records what the viewer asked for, and answers nothing useful.
///
/// The viewer opens a view as soon as a slide loads, so a stub is needed even
/// for a test that never watches anything. Every call is swallowed by the
/// reporter, which is the point — a story must still play when the network is
/// not answering.
class _StubDiscovery implements DiscoveryRepository {
  @override
  Future<Story> story(int id) async => throw UnimplementedError();

  @override
  Future<StoryWatch> reportWatch(int storyId, int watchedSeconds) async =>
      const StoryWatch(watchedSeconds: 0, qualified: false);

  @override
  Future<CustomerHome> home() async => throw UnimplementedError();

  @override
  Future<List<BusinessCard>> discover({
    int page = 1,
    String? state,
    String? search,
    List<String>? interests,
  }) async => const [];

  @override
  Future<List<HomeBanner>> banners() async => const [];

  @override
  Future<List<Story>> stories({int page = 1}) async => const [];

  @override
  Future<void> react(int storyId, String emoji) async {}

  @override
  Future<void> share(int storyId) async {}

  @override
  Future<StoryClaimResult> claimReward(int storyId) async =>
      const StoryClaimResult(success: true, rewardKobo: 200);
}
