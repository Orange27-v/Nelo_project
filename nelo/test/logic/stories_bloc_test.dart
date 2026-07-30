import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/repositories/business_repository.dart';
import 'package:nelo/logic/blocs/business/stories_bloc.dart';
import 'package:nelo/models/business_story.dart';
import 'package:nelo/services/tus_uploader.dart';

/// Posting a story.
///
/// The thing worth pinning down is the gap between "uploaded" and "live".
/// Video has to encode and everything waits for moderation, so a merchant who
/// believes a story is running when it is queued will read their reach as a
/// failure rather than as a delay.
void main() {
  late _StubBusiness business;
  late _StubUploader uploader;
  late File file;

  setUpAll(() {
    file = File('${Directory.systemTemp.path}/nelo-test-story.mp4')
      ..writeAsBytesSync(List.filled(64, 0));
  });

  setUp(() {
    business = _StubBusiness();
    uploader = _StubUploader();
  });

  StoriesBloc build() =>
      StoriesBloc(business: business, uploader: uploader);

  Future<StoriesState> settled(StoriesBloc bloc) =>
      bloc.stream.firstWhere((state) => !state.isUploading);

  test('a video goes straight to Bunny, not through our server', () async {
    final bloc = build();
    final done = settled(bloc);

    bloc.add(StoryPosted(file: file, isVideo: true, planTier: 'free'));

    final state = await done;

    expect(state.posted, isTrue);
    expect(business.intentsCreated, 1);
    expect(uploader.uploads, 1);
    // A forty-megabyte video has no business passing through a PHP worker.
    expect(business.imagesUploaded, 0);

    await bloc.close();
  });

  test('an image is proxied, because Bunny Storage has no presigned upload',
      () async {
    final bloc = build();
    final done = settled(bloc);

    bloc.add(StoryPosted(file: file, isVideo: false, planTier: 'free'));

    await done;

    expect(business.imagesUploaded, 1);
    // The alternative is a zone-wide password, which no phone should hold.
    expect(uploader.uploads, 0);

    await bloc.close();
  });

  test('a failed upload is not reported as a post', () async {
    uploader.failure = const UploadException('The connection dropped.');

    final bloc = build();
    final done = settled(bloc);

    bloc.add(StoryPosted(file: file, isVideo: true, planTier: 'free'));

    final state = await done;

    expect(state.posted, isFalse);
    expect(state.message, 'The connection dropped.');
    expect(state.progress, 0);

    await bloc.close();
  });

  test('a story that is encoding or unreviewed is not live', () {
    final encoding = _story(status: 'uploading', moderation: 'pending');
    final queued = _story(status: 'ready', moderation: 'pending');
    final rejected = _story(status: 'ready', moderation: 'rejected');
    final live = _story(status: 'ready', moderation: 'approved');

    expect(encoding.isLive, isFalse);
    expect(encoding.statusLabel, 'Processing');

    expect(queued.isLive, isFalse);
    expect(queued.statusLabel, 'Awaiting review');

    expect(rejected.isLive, isFalse);
    expect(rejected.statusLabel, 'Not approved');

    expect(live.isLive, isTrue);
    expect(live.statusLabel, 'Live');
  });

  test('an approved story past its window has ended', () {
    final expired = _story(
      status: 'ready',
      moderation: 'approved',
      expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
    );

    // All three conditions have to hold, and this one fails the third.
    expect(expired.isLive, isFalse);
    expect(expired.hasEnded, isTrue);
  });
}

BusinessStory _story({
  required String status,
  required String moderation,
  DateTime? expiresAt,
}) =>
    BusinessStory(
      id: 1,
      kind: 'video',
      status: status,
      moderationStatus: moderation,
      planTier: 'free',
      views: 0,
      reactions: 0,
      shares: 0,
      expiresAt: expiresAt ?? DateTime.now().add(const Duration(hours: 1)),
    );

class _StubBusiness implements BusinessRepository {
  int intentsCreated = 0;
  int imagesUploaded = 0;
  ApiException? failure;

  @override
  Future<StoryUploadIntent> createUploadIntent({
    required String planTier,
    String? caption,
  }) async {
    final error = failure;
    if (error != null) throw error;

    intentsCreated++;

    return const StoryUploadIntent(storyId: 1, upload: {'video_id': 'abc'});
  }

  @override
  Future<int> uploadImageStory({
    required File image,
    required String planTier,
    String? caption,
    int durationSeconds = 5,
    void Function(int sent, int total)? onProgress,
  }) async {
    final error = failure;
    if (error != null) throw error;

    imagesUploaded++;

    return 1;
  }

  @override
  Future<List<BusinessStory>> stories({int page = 1}) async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}

class _StubUploader implements TusUploader {
  int uploads = 0;
  UploadException? failure;

  @override
  Future<void> upload({
    required File file,
    required Map<String, dynamic> intent,
    void Function(double progress)? onProgress,
    String? caption,
  }) async {
    final error = failure;
    if (error != null) throw error;

    uploads++;
    onProgress?.call(1);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}
