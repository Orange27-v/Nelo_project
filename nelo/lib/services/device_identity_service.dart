import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Resolved device identity attributes for anti-fraud and single-device integrity.
class DeviceIdentity {
  const DeviceIdentity({
    required this.fingerprint,
    required this.isPhysical,
    required this.platform,
    this.deviceModel,
  });

  /// SHA-256 hash binding hardware attributes and secure-storage device seed.
  final String fingerprint;

  /// True if verified as physical mobile hardware; false on emulators/simulators.
  final bool isPhysical;

  /// Target platform ('android', 'ios', etc.).
  final String platform;

  /// Human-readable model (e.g. "Samsung Galaxy S23", "iPhone15,2").
  final String? deviceModel;

  Map<String, String> toHeaders() => {
        'X-Device-Fingerprint': fingerprint,
        'X-Device-Is-Physical': isPhysical ? '1' : '0',
        'X-Device-Platform': platform,
        if (deviceModel != null && deviceModel!.isNotEmpty)
          'X-Device-Model': deviceModel!,
      };
}

/// Gathers hardware attributes and maintains a secure persistent seed to identify
/// physical devices and enforce Nelo's multi-account and emulator guardrails.
class DeviceIdentityService {
  DeviceIdentityService({
    DeviceInfoPlugin? deviceInfo,
    FlutterSecureStorage? storage,
  })  : _deviceInfo = deviceInfo ?? DeviceInfoPlugin(),
        _storage = storage ??
            const FlutterSecureStorage(
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
              mOptions: MacOsOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
            );

  final DeviceInfoPlugin _deviceInfo;
  final FlutterSecureStorage _storage;

  static const _seedKey = 'nelo.device.seed';

  DeviceIdentity? _cached;

  /// Generates or retrieves the device fingerprint and hardware profile.
  ///
  /// Caches the result in memory for the life of the session to avoid redundant
  /// platform channel roundtrips on every HTTP request.
  Future<DeviceIdentity> getIdentity() async {
    if (_cached != null) {
      return _cached!;
    }

    final seed = await _getOrCreatePersistentSeed();

    if (kIsWeb) {
      final raw = '$seed:web-browser';
      _cached = DeviceIdentity(
        fingerprint: sha256.convert(utf8.encode(raw)).toString(),
        isPhysical: false,
        platform: 'web',
        deviceModel: 'browser',
      );
      return _cached!;
    }

    try {
      if (Platform.isAndroid) {
        final android = await _deviceInfo.androidInfo;
        final raw =
            '$seed:android:${android.brand}:${android.model}:${android.hardware}:${android.id}';
        final hash = sha256.convert(utf8.encode(raw)).toString();
        final model = '${android.brand} ${android.model}'.trim();

        _cached = DeviceIdentity(
          fingerprint: hash,
          isPhysical: android.isPhysicalDevice,
          platform: 'android',
          deviceModel: model.isNotEmpty ? model : 'Android Device',
        );
        return _cached!;
      } else if (Platform.isIOS) {
        final ios = await _deviceInfo.iosInfo;
        final vendorId = ios.identifierForVendor ?? 'unknown-vendor';
        final raw = '$seed:ios:${ios.model}:${ios.utsname.machine}:$vendorId';
        final hash = sha256.convert(utf8.encode(raw)).toString();
        final model = ios.utsname.machine.isNotEmpty ? ios.utsname.machine : ios.model;

        _cached = DeviceIdentity(
          fingerprint: hash,
          isPhysical: ios.isPhysicalDevice,
          platform: 'ios',
          deviceModel: model.isNotEmpty ? model : 'iOS Device',
        );
        return _cached!;
      }
    } catch (_) {
      // In unit test runners or desktop platforms without mobile platform channels:
    }

    final fallbackRaw = '$seed:generic-client';
    _cached = DeviceIdentity(
      fingerprint: sha256.convert(utf8.encode(fallbackRaw)).toString(),
      isPhysical: false,
      platform: Platform.operatingSystem,
      deviceModel: 'generic-device',
    );
    return _cached!;
  }

  /// Retrieves the persistent hardware seed from secure storage or generates
  /// a cryptographically secure 256-bit random seed.
  Future<String> _getOrCreatePersistentSeed() async {
    try {
      final existing = await _storage.read(key: _seedKey);
      if (existing != null && existing.isNotEmpty) {
        return existing;
      }

      final random = Random.secure();
      final bytes = List<int>.generate(32, (_) => random.nextInt(256));
      final generated =
          bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

      await _storage.write(key: _seedKey, value: generated);
      return generated;
    } catch (_) {
      // Fallback if secure storage is unavailable (e.g. test environment)
      return 'fallback-nelo-device-seed-0000000000';
    }
  }
}
