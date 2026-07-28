import 'package:nelo/data/api_client.dart';
import 'package:nelo/models/connection.dart';
import 'package:nelo/models/sync_request.dart';

/// Syncs, from the customer's side.
///
/// The shape of this repository follows the rule it serves: asking is cheap
/// and reversible, accepting is neither. [requestSync] returns a request with
/// no number on it; [accept] is the only call that returns one, because that
/// is the moment both sides agreed to the exchange.
class SyncRepository {
  SyncRepository({required ApiClient api}) : _api = api;

  final ApiClient _api;

  /// Unanswered asks, in both directions.
  Future<List<SyncRequest>> requests({int page = 1}) async {
    final body = await _api.get('/customer/syncs/requests', query: {
      'page': page,
    });

    return (body['data'] as List)
        .map((json) => SyncRequest.fromJson(json as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<List<Connection>> connections({int page = 1}) async {
    final body = await _api.get('/customer/syncs/connections', query: {
      'page': page,
    });

    return (body['data'] as List)
        .map((json) => Connection.fromJson(json as Map<String, dynamic>))
        .toList(growable: false);
  }

  /// The customer reaching out first, from Discover or a story.
  ///
  /// This opens nothing and discloses nothing — it is an ask. The reward and
  /// the numbers wait for the merchant to accept, which is why the caller must
  /// not tell anybody they are "synced" on the strength of this.
  Future<SyncRequest> requestSync(int businessId) async => SyncRequest.fromJson(
        await _api.post('/customer/syncs', body: {'business_id': businessId}),
      );

  /// Accept — the connection opens, the reward is reserved and the numbers are
  /// exchanged, in one server transaction.
  ///
  /// The returned [Connection] carries the merchant's number precisely once.
  /// Write it to the device and let the object go.
  Future<Connection> accept(int requestId) async => Connection.fromJson(
        await _api.post('/customer/syncs/requests/$requestId/accept'),
      );

  Future<void> decline(int requestId) =>
      _api.post('/customer/syncs/requests/$requestId/decline');

  /// What unsyncing would cost, so the confirmation can say it out loud (R6).
  Future<UnsyncPreview> unsyncPreview(int connectionId) async =>
      UnsyncPreview.fromJson(
        await _api.get('/customer/syncs/connections/$connectionId/'
            'unsync-preview'),
      );

  Future<Connection> unsync(int connectionId) async => Connection.fromJson(
        await _api.post('/customer/syncs/connections/$connectionId/unsync'),
      );

  /// Report a business. Deliberately does not break the connection or forfeit
  /// the reward — an administrator decides, otherwise "flag them" becomes a
  /// way to claw money back.
  Future<void> flag(int connectionId, {required String reason, String? detail}) =>
      _api.post('/customer/syncs/connections/$connectionId/flag', body: {
        'reason': reason,
        if (detail != null && detail.isNotEmpty) 'detail': detail,
      });
}
