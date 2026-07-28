import 'package:nelo/data/api_client.dart';
import 'package:nelo/models/money.dart';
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

}
