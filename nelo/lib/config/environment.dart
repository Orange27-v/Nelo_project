import 'dart:io';

import 'package:flutter/foundation.dart';

/// Where the API lives.
///
/// Overridable at build time so a release build cannot accidentally ship
/// pointing at a laptop:
///
///   flutter run --dart-define=NELO_API_URL=https://api.nelo.app
///
/// The local default differs per platform because "localhost" means the device
/// itself: the Android emulator reaches the host machine on 10.0.2.2, while the
/// iOS simulator shares the host's loopback.
class Environment {
  const Environment._();

  static const _override = String.fromEnvironment('NELO_API_URL');

  static String get apiBaseUrl {
    if (_override.isNotEmpty) return _override;

    if (kReleaseMode) {
      throw StateError(
        'A release build needs --dart-define=NELO_API_URL. Refusing to '
        'default to a development host.',
      );
    }

    final host = !kIsWeb && Platform.isAndroid ? '10.0.2.2' : '127.0.0.1';

    return 'http://$host:8000/api/v1';
  }

  /// Where files served by the API host live.
  ///
  /// The API answers with rooted paths for uploaded artwork — "/storage/..." —
  /// rather than absolute URLs, because the server does not know the host the
  /// device reached it on. Joining them needs the origin without the version
  /// prefix.
  static String get assetBaseUrl {
    final base = apiBaseUrl;
    final api = base.indexOf('/api/');

    return api == -1 ? base : base.substring(0, api);
  }

  /// Slow enough for a Nigerian mobile network on a bad day, short enough that
  /// a dead connection does not leave a spinner on screen for a minute.
  static const connectTimeout = Duration(seconds: 15);
  static const receiveTimeout = Duration(seconds: 30);
}
