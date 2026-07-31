import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/repositories/notification_repository.dart';

/// Push, on the device.
///
/// Deliberately does very little. The inbox is the product — everything the
/// server sends is there whether or not push works — so this layer only has to
/// register a token, surface a banner while the app is open, and tell the app
/// where a tap should go. Nothing here is load-bearing for correctness.
///
/// It is also entirely optional at runtime. Firebase may be unconfigured, the
/// person may have declined, and on iOS there may be no APNs key on the
/// project at all — every one of those is an ordinary state that costs the
/// inbox nothing.
class PushService {
  PushService({required NotificationRepository notifications})
      : _notifications = notifications;

  final NotificationRepository _notifications;

  final _local = FlutterLocalNotificationsPlugin();

  /// The token currently registered, so sign-out can withdraw exactly it.
  String? _token;

  /// Called when a notification is tapped, with the route the server chose.
  void Function(String route)? onOpened;

  /// Called when one arrives while the app is in the foreground, so the badge
  /// can move without waiting for the next poll.
  VoidCallback? onReceived;

  /// Android needs a channel declared before anything can be shown on it, and
  /// the id has to match what the server sets on the message.
  static const _channel = AndroidNotificationChannel(
    'nelo_default',
    'Nelo',
    description: 'Syncs, rewards and withdrawals.',
    importance: Importance.high,
  );

  /// Ask for permission and register.
  ///
  /// Returns whether push is now working. A false is not an error — it means
  /// the inbox is doing the job on its own.
  Future<bool> start() async {
    try {
      final settings = await FirebaseMessaging.instance.requestPermission();

      if (settings.authorizationStatus != AuthorizationStatus.authorized &&
          settings.authorizationStatus != AuthorizationStatus.provisional) {
        return false;
      }

      await _prepareLocal();

      final token = await FirebaseMessaging.instance.getToken();

      if (token == null) {
        // On iOS this is the normal answer when the Firebase project has no
        // APNs key: FCM has nothing to mint a token against. Android does not
        // hit this path.
        return false;
      }

      await _register(token);

      // FCM rotates tokens on its own — after a restore, a reinstall, or at
      // its own discretion — and a stale one silently stops delivering.
      FirebaseMessaging.instance.onTokenRefresh.listen(_register);

      FirebaseMessaging.onMessage.listen((_) => onReceived?.call());
      FirebaseMessaging.onMessageOpenedApp.listen(_handleOpen);

      // The app may have been launched by a tap while it was terminated.
      final initial = await FirebaseMessaging.instance.getInitialMessage();

      if (initial != null) _handleOpen(initial);

      return true;
    } on Exception catch (error) {
      // Firebase not configured, no Google Play services, no network at
      // launch. None of these should stop the app starting.
      debugPrint('Push unavailable: $error');

      return false;
    }
  }

  /// Withdraw this device.
  ///
  /// Called on sign-out. Without it the next person to use a shared phone
  /// receives the last person's notifications — so a failure here is worth
  /// swallowing but not worth skipping.
  Future<void> stop() async {
    final token = _token;

    if (token != null) {
      try {
        await _notifications.forgetPushToken(token);
      } on ApiException {
        // Already signed out by this point. The server retires the token on
        // its first rejected send anyway.
      }
    }

    _token = null;

    try {
      await FirebaseMessaging.instance.deleteToken();
    } on Exception {
      // Nothing further to do — the server no longer has it.
    }
  }

  Future<void> _register(String token) async {
    try {
      await _notifications.registerPushToken(
        token: token,
        platform: Platform.isIOS ? 'ios' : 'android',
        deviceName: await _deviceName(),
      );

      _token = token;
    } on ApiException catch (error) {
      // The inbox still works. Retrying on the next launch is enough.
      debugPrint('Could not register for push: ${error.message}');
    }
  }

  void _handleOpen(RemoteMessage message) {
    final route = message.data['route'];

    if (route is String && route.isNotEmpty) onOpened?.call(route);
  }

  /// Foreground banners.
  ///
  /// iOS shows these itself once asked; Android suppresses them while the app
  /// is open, so the channel exists for the OS to draw on when it is not.
  Future<void> _prepareLocal() async {
    await _local.initialize(
      settings: const InitializationSettings(
        // A bare drawable name, not '@mipmap/...': the plugin passes this
        // straight to Resources.getIdentifier(name, "drawable", package),
        // which does not understand the '@type/' prefix and answers 0 — and a
        // small icon of 0 draws as a blank square.
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(),
      ),
      onDidReceiveNotificationResponse: (response) {
        final route = response.payload;

        if (route != null && route.isNotEmpty) onOpened?.call(route);
      },
    );

    await _local
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);

    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  /// Which phone this is, so somebody can recognise it in a device list.
  /// Best-effort: a missing name costs nothing.
  Future<String?> _deviceName() async {
    try {
      final info = DeviceInfoPlugin();

      if (Platform.isIOS) return (await info.iosInfo).name;

      final android = await info.androidInfo;

      return '${android.manufacturer} ${android.model}';
    } on Exception {
      return null;
    }
  }
}
