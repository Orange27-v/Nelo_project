import 'package:nelo/data/api_client.dart';
import 'package:nelo/models/customer_profile.dart';
import 'package:nelo/models/interest_option.dart';
import 'package:nelo/models/session.dart';

/// The signup funnel's writes.
///
/// Every step returns a fresh [Session], because the server recomputes
/// `next_step` on each write — the app never decides for itself that a step is
/// finished. That is what lets a funnel abandoned on one device resume exactly
/// where it stopped on another.
class OnboardingRepository {
  OnboardingRepository({required ApiClient api}) : _api = api;

  final ApiClient _api;

  List<InterestOption>? _catalogue;

  /// The category catalogue.
  ///
  /// Cached for the launch: it is 210 rows that change about never, and both
  /// signup funnels plus two settings screens ask for it.
  Future<List<InterestOption>> interests({bool refresh = false}) async {
    if (_catalogue != null && !refresh) return _catalogue!;

    final body = await _api.get('/interests');

    return _catalogue = (body['data'] as List)
        .map((json) => InterestOption.fromJson(json as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<Session> setLocation({
    required String state,
    required String lga,
  }) async =>
      Session.fromJson(
        await _api.put('/customer/location', body: {'state': state, 'lga': lga}),
      );

  /// Replaces the whole set.
  ///
  /// Dropping a category has to actually revoke that reach, so this is a
  /// replace rather than an add — the server `sync()`s it for the same reason.
  Future<Session> setInterests(List<String> slugs) async => Session.fromJson(
        await _api.put('/customer/interests', body: {'interests': slugs}),
      );

  Future<Session> setProfile({
    required String name,
    String? gender,
    DateTime? dateOfBirth,
    String? bio,
  }) async =>
      Session.fromJson(await _api.put('/customer/profile', body: {
        'name': name,
        if (gender != null && gender.isNotEmpty) 'gender': gender,
        if (dateOfBirth != null)
          'dob': dateOfBirth.toIso8601String().split('T').first,
        if (bio != null && bio.isNotEmpty) 'bio': bio,
      }));

  /// Records acceptance.
  ///
  /// The version is NOT sent: the server stamps the current one. A client that
  /// could name the version it was agreeing to could claim acceptance of a text
  /// it never displayed.
  Future<Session> acceptTerms({String documentId = 'terms.user'}) async =>
      Session.fromJson(
        await _api.post('/customer/consent', body: {'document_id': documentId}),
      );

  /// Reports what the OS actually granted.
  ///
  /// On the shared routes, not the customer ones: permissions belong to the
  /// account and the device, and the merchant funnel reaches this step already
  /// holding a business token.
  ///
  /// `contactPermission` is load-bearing rather than informational — without it
  /// the device cannot write the contact that completes a sync, and the server
  /// holds the account out of every lead search so no merchant pays to reach
  /// somebody who physically cannot accept.
  Future<Session> setPermissions({
    bool? contacts,
    bool? notifications,
  }) async =>
      Session.fromJson(await _api.put('/me/permissions', body: {
        if (contacts != null) 'contact_permission': contacts,
        if (notifications != null) 'notification_permission': notifications,
      }));

  /// The profile screen's own figures: activity totals, the consent on record
  /// and how many businesses hold this person's number.
  Future<CustomerProfile> profile() async =>
      CustomerProfile.fromJson(await _api.get('/customer/profile'));

  /// The customer's reach controls.
  ///
  /// Consent, not preferences. With `allowSyncing` off the account disappears
  /// from every lead search at once — see `User::isReachable()` — and existing
  /// connections are deliberately left standing, because breaking them would
  /// forfeit rewards already earned. `pauseEarnings` stops new rewards opening
  /// without unsyncing anybody.
  ///
  /// Both are optional so one switch can be flipped without sending the other
  /// back: a payload that omitted a field and turned it off would silently
  /// re-open somebody to businesses they had shut out.
  Future<Session> setSettings({bool? allowSyncing, bool? pauseEarnings}) async =>
      Session.fromJson(await _api.put('/customer/settings', body: {
        if (allowSyncing != null) 'allow_syncing': allowSyncing,
        if (pauseEarnings != null) 'pause_earnings': pauseEarnings,
      }));

  /// Erase the account.
  ///
  /// The server anonymises rather than deletes: financial records have to
  /// survive for the ledger to stay sound, so the personal data goes and the
  /// rows that money depends on remain, with nobody attached to them.
  ///
  /// Refuses while there is money to lose — `balance_remaining`, or a payout
  /// still in flight — and those refusals are shown rather than swallowed.
  Future<void> deleteAccount() => _api.delete('/me');

}
