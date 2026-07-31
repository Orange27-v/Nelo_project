import 'dart:io';

import 'package:nelo/data/api_client.dart';
import 'package:nelo/models/app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// What the server says about which builds may still run.
///
/// The one repository whose failure must never be visible: if this cannot
/// reach the server it answers "nothing to do", because the alternative is an
/// app that blocks itself whenever the network hiccups.
class AppRepository {
  AppRepository({required ApiClient api}) : _api = api;

  final ApiClient _api;

  int? _build;

  /// The running build number — versionCode on Android, CFBundleVersion on
  /// iOS. Read once and held; it cannot change without the process restarting.
  Future<int> currentBuild() async {
    if (_build != null) return _build!;

    final info = await PackageInfo.fromPlatform();

    return _build = int.tryParse(info.buildNumber) ?? 0;
  }

  Future<String> currentVersion() async =>
      (await PackageInfo.fromPlatform()).version;

  /// The floor for this platform.
  ///
  /// Every failure answers [AppUpdate.unknown], which blocks nobody. That
  /// includes a malformed body: a response this cannot understand is not
  /// grounds for locking somebody out of their wallet.
  Future<AppUpdate> requirement() async {
    try {
      final body = await _api.get('/app-version', query: {
        'platform': Platform.isIOS ? 'ios' : 'android',
      });

      return AppUpdate.fromJson(body);
    } on Object {
      return AppUpdate.unknown;
    }
  }
}
