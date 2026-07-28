import 'package:nelo/data/api_client.dart';
import 'package:nelo/models/money.dart';
import 'package:nelo/models/wallet.dart';

/// The customer's money.
///
/// Nothing here computes a balance. Every figure comes off the double-entry
/// ledger on the server, because a second place that adds up rewards is a
/// second place that can be wrong — and the one that is wrong will be the one
/// the customer is looking at.
class WalletRepository {
  WalletRepository({required ApiClient api}) : _api = api;

  final ApiClient _api;

  /// Cached for the life of the session. The bank list is ~200 entries, it is
  /// the same for everybody, and re-fetching it every time somebody opens the
  /// account sheet is a round trip in front of a withdrawal.
  List<Bank>? _banks;

  Future<WalletSummary> summary() async =>
      WalletSummary.fromJson(await _api.get('/customer/wallet'));

  Future<List<PendingReward>> pending() async {
    final body = await _api.get('/customer/wallet/pending');

    return (body['data'] as List)
        .map((json) => PendingReward.fromJson(json as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<List<LedgerTransaction>> transactions({int page = 1}) async {
    final body = await _api.get(
      '/customer/wallet/transactions',
      query: {'page': page},
    );

    return (body['data'] as List)
        .map((json) => LedgerTransaction.fromJson(json as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<List<PayoutAccount>> bankAccounts() async {
    final body = await _api.get('/customer/wallet/bank-accounts');

    return (body['data'] as List)
        .map((json) => PayoutAccount.fromJson(json as Map<String, dynamic>))
        .toList(growable: false);
  }

  /// The bank list, with codes.
  ///
  /// Fetched rather than shipped: a name alone cannot create a transfer
  /// recipient, and the list changes whenever a bank merges or a new
  /// microfinance bank is licensed.
  Future<List<Bank>> banks({bool refresh = false}) async {
    if (!refresh && _banks != null) return _banks!;

    final body = await _api.get('/banks');

    return _banks = (body['data'] as List)
        .map((json) => Bank.fromJson(json as Map<String, dynamic>))
        .toList(growable: false);
  }

  /// Add a payout destination.
  ///
  /// The account name is deliberately not a parameter. The server resolves it
  /// with the bank and stores their answer — a name typed by the customer that
  /// does not match the number is how money reaches a stranger.
  Future<PayoutAccount> addBankAccount({
    required String accountNumber,
    required Bank bank,
  }) async =>
      PayoutAccount.fromJson(await _api.post(
        '/customer/wallet/bank-accounts',
        body: {
          'account_number': accountNumber,
          'bank_code': bank.code,
          'bank_name': bank.name,
        },
      ));

  /// Withdraw.
  ///
  /// Sends kobo, never naira: a float crossing this boundary is a rounding
  /// error in somebody's payout. Every bound is re-checked server-side
  /// whatever the screen allowed, so a failure here is information rather than
  /// a bug to route around.
  Future<PayoutRequest> withdraw({
    required Money amount,
    required PayoutAccount account,
  }) async {
    final body = await _api.post('/customer/wallet/withdraw', body: {
      'amount_kobo': amount.kobo,
      'bank_account_id': account.id,
    });

    return PayoutRequest.fromJson(body);
  }

  Future<List<Payout>> payouts({int page = 1}) async {
    final body = await _api.get('/customer/wallet/payouts', query: {
      'page': page,
    });

    return (body['data'] as List)
        .map((json) => Payout.fromJson(json as Map<String, dynamic>))
        .toList(growable: false);
  }
}
