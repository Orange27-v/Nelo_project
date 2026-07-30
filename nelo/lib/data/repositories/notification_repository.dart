import 'package:nelo/data/api_client.dart';
import 'package:nelo/models/app_notification.dart';

/// The inbox, and where to push.
///
/// Every read is scoped server-side to the profile the current token was
/// minted for, so switching to the business side genuinely changes what comes
/// back — the app does not filter, and could not be talked into showing the
/// other side's notifications by a crafted response.
class NotificationRepository {
  NotificationRepository({required ApiClient api}) : _api = api;

  final ApiClient _api;

  Future<List<AppNotification>> inbox({int page = 1}) async {
    final body = await _api.get('/notifications', query: {'page': page});

    return (body['data'] as List)
        .map((json) => AppNotification.fromJson(json as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<int> unreadCount() async {
    final body = await _api.get('/notifications/unread-count');

    return body['unread'] as int? ?? 0;
  }

  Future<void> markRead(String id) =>
      _api.post('/notifications/$id/read');

  Future<void> markAllRead() => _api.post('/notifications/read-all');

  /// Register this device for push.
  ///
  /// The token is FCM's, not ours, and it rotates on its own — so this is
  /// called on every launch as well as after the permission prompt, and the
  /// server upserts rather than duplicating.
  Future<void> registerPushToken({
    required String token,
    required String platform,
    String? deviceName,
  }) =>
      _api.post('/push-tokens', body: {
        'token': token,
        'platform': platform,
        if (deviceName != null && deviceName.isNotEmpty)
          'device_name': deviceName,
      });

  /// Stop pushing to this device.
  ///
  /// Called on sign-out, and it matters as much as registering: without it the
  /// next person to use a shared phone receives the last person's
  /// notifications.
  Future<void> forgetPushToken(String token) =>
      _api.delete('/push-tokens', body: {'token': token});
}
