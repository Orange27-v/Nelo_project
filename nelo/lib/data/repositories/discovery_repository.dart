import 'package:nelo/data/api_client.dart';
import 'package:nelo/models/business_card.dart';
import 'package:nelo/models/customer_home.dart';
import 'package:nelo/models/home_banner.dart';
import 'package:nelo/models/story.dart';

/// What a customer sees: their home screen, Discover, and the story rail.
///
/// All three are bounded by the same consent line. The server only returns
/// businesses whose audience includes a category this customer chose, so
/// nothing here can widen that reach — a story is not a way around Discover,
/// and Discover is not a way around the categories they picked.
class DiscoveryRepository {
  DiscoveryRepository({required ApiClient api}) : _api = api;

  final ApiClient _api;

  Future<CustomerHome> home() async =>
      CustomerHome.fromJson(await _api.get('/customer/home'));

  Future<List<BusinessCard>> discover({
    String? search,
    String? state,
    List<String>? interests,
    int page = 1,
  }) async {
    final body = await _api.get('/customer/discover', query: {
      'page': page,
      if (search != null && search.isNotEmpty) 'search': search,
      if (state != null && state.isNotEmpty) 'state': state,
      if (interests != null && interests.isNotEmpty) 'interests': interests,
    });

    return (body['data'] as List)
        .map((json) => BusinessCard.fromJson(json as Map<String, dynamic>))
        .toList(growable: false);
  }

  /// The promotional carousel.
  ///
  /// Managed in the back office rather than compiled into the app, so a
  /// promotion can change without a release. An empty list is an ordinary
  /// answer and the carousel collapses.
  Future<List<HomeBanner>> banners() async {
    final body = await _api.get('/banners');

    return (body['data'] as List)
        .map((json) => HomeBanner.fromJson(json as Map<String, dynamic>))
        .toList(growable: false);
  }

  /// The status rail.
  ///
  /// Every URL in the result is signed and expires with its story, so the list
  /// is not worth caching — re-fetch rather than hold.
  Future<List<Story>> stories({int page = 1}) async {
    final body = await _api.get('/customer/stories', query: {'page': page});

    return (body['data'] as List)
        .map((json) => Story.fromJson(json as Map<String, dynamic>))
        .toList(growable: false);
  }

  /// One story, freshly signed, and counted as a view.
  ///
  /// Throws `GoneException` when it has ended — which is the honest answer,
  /// because the merchant's paid window is over.
  Future<Story> story(int id) async =>
      Story.fromJson(await _api.get('/customer/stories/$id'));

  /// Report how much of a story has been watched.
  ///
  /// Cumulative seconds, not a delta: a heartbeat lost on a bad connection
  /// would otherwise cost the viewer the watch time it carried, and this
  /// number is what decides whether they are paid.
  ///
  /// Answers what the server credited, which is not always what was sent — it
  /// clamps against the story's length and against how long the story has
  /// actually been open.
  Future<StoryWatch> reportWatch(int storyId, int watchedSeconds) async {
    final body = await _api.post(
      '/customer/stories/$storyId/watch',
      body: {'watched_seconds': watchedSeconds},
    );

    return StoryWatch.fromJson(body);
  }

  /// Explicitly claim the reward for watching a qualified story.
  Future<StoryClaimResult> claimReward(int storyId) async {
    final body = await _api.post('/customer/stories/$storyId/claim');
    return StoryClaimResult.fromJson(body);
  }

  Future<void> react(int storyId, String emoji) =>
      _api.post('/customer/stories/$storyId/react', body: {'emoji': emoji});

  Future<void> share(int storyId) =>
      _api.post('/customer/stories/$storyId/share');
}
