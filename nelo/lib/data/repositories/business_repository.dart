import 'dart:io';

import 'package:dio/dio.dart';

import 'package:nelo/data/api_client.dart';
import 'package:nelo/models/business_story.dart';
import 'package:nelo/models/insights.dart';
import 'package:nelo/models/connection.dart';
import 'package:nelo/models/lead.dart';
import 'package:nelo/models/money.dart';
import 'package:nelo/models/sync_request.dart';
import 'package:nelo/models/wallet.dart';
import 'package:nelo/models/session.dart';

/// The merchant side of an account.
///
/// Creating the profile goes through [SessionRepository], because it is done
/// with a CUSTOMER token — a business token cannot exist until the profile
/// does — and it returns a new session. Everything after that is here.
class BusinessRepository {
  BusinessRepository({required ApiClient api}) : _api = api;

  final ApiClient _api;

  /// Edit the merchant's own details.
  ///
  /// There is no verification field. Verification is a commercial lever that
  /// raises visibility in Discover, so the server only accepts it from an
  /// administrator — sending it from here would be silently dropped.
  Future<Session> updateProfile({
    String? name,
    String? category,
    String? tagline,
    String? description,
    String? email,
    String? phone,
    String? address,
    String? state,
    String? lga,
    Map<String, String>? workingHours,
    bool? allowBusinessSync,
  }) async =>
      Session.fromJson(await _api.put('/business/profile', body: {
        if (name != null) 'name': name,
        if (category != null) 'category': category,
        if (tagline != null) 'tagline': tagline,
        if (description != null) 'description': description,
        if (email != null) 'email': email,
        if (phone != null) 'phone': phone,
        if (address != null) 'address': address,
        if (state != null) 'state': state,
        if (lga != null) 'lga': lga,
        if (workingHours != null) 'working_hours': workingHours,
        if (allowBusinessSync != null) 'allow_business_sync': allowBusinessSync,
      }));

  /// Who this business wants to reach, by slug.
  ///
  /// A replace: dropping a category narrows the audience rather than merely
  /// failing to widen it. An empty list is allowed and reaches nobody.
  Future<Session> setAudience(List<String> slugs) async => Session.fromJson(
        await _api.put('/business/audience', body: {'audience': slugs}),
      );

  // --- Wallet ---------------------------------------------------------------

  /// Available and held, plus how many syncs the available balance buys.
  ///
  /// The merchant's wallet is separate from the customer's in every sense:
  /// different ledger account, different rules, and money only ever flows one
  /// way — in by top-up, out by sync. There is no withdrawal.
  Future<BusinessWallet> wallet() async =>
      BusinessWallet.fromJson(await _api.get('/business/wallet'));

  Future<List<LedgerTransaction>> transactions({int page = 1}) async {
    final body = await _api.get('/business/wallet/transactions', query: {
      'page': page,
    });

    return (body['data'] as List)
        .map((json) => LedgerTransaction.fromJson(json as Map<String, dynamic>))
        .toList(growable: false);
  }

  /// Start a top-up.
  ///
  /// Returns a checkout URL and nothing else. The balance moves when the
  /// webhook confirms the money — a merchant coming back from the browser
  /// proves nothing, because they may simply have closed the page.
  Future<TopUp> startTopUp(Money amount) async => TopUp.fromJson(
        await _api.post('/business/wallet/top-up', body: {
          'amount_kobo': amount.kobo,
        }),
      );

  Future<List<TopUp>> topUps({int page = 1}) async {
    final body = await _api.get('/business/wallet/top-ups', query: {
      'page': page,
    });

    return (body['data'] as List)
        .map((json) => TopUp.fromJson(json as Map<String, dynamic>))
        .toList(growable: false);
  }


  // --- Dashboard, leads and syncs -------------------------------------------

  /// The merchant dashboard, in one call.
  ///
  /// Returned raw because the payload carries two things the caller wants
  /// separately — the summary and the wallet — and splitting it into two
  /// round trips to keep the types tidy would cost a second on every open.
  Future<Map<String, dynamic>> homeRaw() => _api.get('/business/home');

  /// Customers this business may ask.
  ///
  /// The server only returns people whose chosen categories overlap this
  /// merchant's audience, so nothing here can widen reach — a filter is a way
  /// to narrow the consent boundary, never to cross it. No result carries a
  /// phone number.
  Future<List<Lead>> leads({
    String? search,
    String? state,
    String? lga,
    List<String>? interests,
    int? activeWithinDays,
    int page = 1,
  }) async {
    final body = await _api.get('/business/leads', query: {
      'page': page,
      if (search != null && search.isNotEmpty) 'search': search,
      if (state != null && state.isNotEmpty) 'state': state,
      if (lga != null && lga.isNotEmpty) 'lga': lga,
      if (interests != null && interests.isNotEmpty) 'interests': interests,
      if (activeWithinDays != null) 'active_within_days': activeWithinDays,
    });

    return (body['data'] as List)
        .map((json) => Lead.fromJson(json as Map<String, dynamic>))
        .toList(growable: false);
  }

  /// Ask several customers at once.
  ///
  /// Per-customer rather than all-or-nothing: one lead who has since paused
  /// their earnings must not sink a batch of fifty. The skipped list comes
  /// back with reasons, and the caller is expected to show them — a bare
  /// count leaves a merchant guessing at why forty went and ten did not.
  Future<BulkSyncResult> syncLeads(List<int> userIds) async =>
      BulkSyncResult.fromJson(await _api.post(
        '/business/leads/sync',
        body: {'user_ids': userIds},
      ));

  Future<List<SyncRequest>> requests({int page = 1}) async {
    final body = await _api.get('/business/syncs/requests', query: {
      'page': page,
    });

    return (body['data'] as List)
        .map((json) => SyncRequest.fromJson(json as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<List<Connection>> connections({int page = 1}) async {
    final body = await _api.get('/business/syncs/connections', query: {
      'page': page,
    });

    return (body['data'] as List)
        .map((json) => Connection.fromJson(json as Map<String, dynamic>))
        .toList(growable: false);
  }

  /// Accept a customer's ask.
  ///
  /// This is where the merchant is charged and where the customer's number is
  /// disclosed, in one server transaction. The returned connection carries the
  /// number precisely once — write it to the device and let the object go.
  Future<Connection> accept(int requestId) async => Connection.fromJson(
        await _api.post('/business/syncs/requests/$requestId/accept'),
      );

  Future<void> decline(int requestId) =>
      _api.post('/business/syncs/requests/$requestId/decline');

  /// Drop a connection.
  ///
  /// Deliberately does NOT forfeit the customer's reward: a business that
  /// could take a connection, drop it inside the window and keep its money
  /// would be paying nothing for the contact it already saved.
  Future<Connection> remove(int connectionId) async => Connection.fromJson(
        await _api.post('/business/syncs/connections/$connectionId/remove'),
      );

  Future<void> flag(
    int connectionId, {
    required String reason,
    String? detail,
  }) =>
      _api.post('/business/syncs/connections/$connectionId/flag', body: {
        'reason': reason,
        if (detail != null && detail.isNotEmpty) 'detail': detail,
      });


  // --- Stories and insights -------------------------------------------------

  Future<List<BusinessStory>> stories({int page = 1}) async {
    final body = await _api.get('/business/stories', query: {'page': page});

    return (body['data'] as List)
        .map((json) => BusinessStory.fromJson(json as Map<String, dynamic>))
        .toList(growable: false);
  }

  /// Reserve a video upload.
  ///
  /// Returns a TUS endpoint and a signature scoped to one video for a few
  /// minutes. The device uploads straight to Bunny — a forty-megabyte video
  /// has no business passing through a PHP worker, and TUS resumes when a
  /// mobile connection drops rather than starting the whole thing again.
  Future<StoryUploadIntent> createUploadIntent({
    required String planTier,
    String? caption,
  }) async =>
      StoryUploadIntent.fromJson(await _api.post(
        '/business/stories/upload-intent',
        body: {
          'plan_tier': planTier,
          if (caption != null && caption.isNotEmpty) 'caption': caption,
        },
      ));

  /// Post an image story.
  ///
  /// Proxied through our server rather than uploaded directly, because Bunny
  /// Storage has no per-object presigned upload — only a zone-wide password,
  /// which no phone should ever hold. Images are small enough that this is a
  /// fair trade; video is not, which is why it takes the other path.
  Future<int> uploadImageStory({
    required File image,
    required String planTier,
    String? caption,
    int durationSeconds = 5,
    void Function(int sent, int total)? onProgress,
  }) async {
    final body = await _api.upload(
      '/business/stories/image',
      form: FormData.fromMap({
        'image': await MultipartFile.fromFile(image.path),
        'plan_tier': planTier,
        'duration_seconds': durationSeconds,
        if (caption != null && caption.isNotEmpty) 'caption': caption,
      }),
      onProgress: onProgress,
    );

    return body['story_id'] as int;
  }

  /// Take a story down.
  ///
  /// The server marks it expired rather than deleting it: the record of what
  /// was posted has to survive the removal.
  Future<void> deleteStory(int storyId) =>
      _api.delete('/business/stories/$storyId');

  /// What actually happened, over a chosen window.
  Future<BusinessInsights> insights({int periodDays = 30}) async =>
      BusinessInsights.fromJson(await _api.get(
        '/business/insights',
        query: {'period': periodDays},
      ));

}
