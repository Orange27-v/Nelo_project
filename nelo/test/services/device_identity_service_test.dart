import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/services/device_identity_service.dart';

import '../support/fake_storage.dart';

void main() {
  group('DeviceIdentity', () {
    test('toHeaders maps all attributes accurately', () {
      const identity = DeviceIdentity(
        fingerprint: 'test-fingerprint-sha256-hash',
        isPhysical: true,
        platform: 'android',
        deviceModel: 'Samsung Galaxy S23',
      );

      final headers = identity.toHeaders();

      expect(headers['X-Device-Fingerprint'], 'test-fingerprint-sha256-hash');
      expect(headers['X-Device-Is-Physical'], '1');
      expect(headers['X-Device-Platform'], 'android');
      expect(headers['X-Device-Model'], 'Samsung Galaxy S23');
    });

    test('toHeaders outputs 0 for non-physical devices', () {
      const identity = DeviceIdentity(
        fingerprint: 'emulator-fingerprint-hash',
        isPhysical: false,
        platform: 'android',
      );

      final headers = identity.toHeaders();

      expect(headers['X-Device-Fingerprint'], 'emulator-fingerprint-hash');
      expect(headers['X-Device-Is-Physical'], '0');
      expect(headers['X-Device-Platform'], 'android');
      expect(headers.containsKey('X-Device-Model'), isFalse);
    });
  });

  group('DeviceIdentityService', () {
    late FakeStorage storage;

    setUp(() {
      storage = FakeStorage();
    });

    test('generates persistent seed and consistent fingerprint across calls', () async {
      final service = DeviceIdentityService(storage: storage);

      final identity1 = await service.getIdentity();
      expect(identity1.fingerprint, isNotEmpty);
      expect(identity1.fingerprint.length, 64); // SHA-256 hex length

      final storedSeed = storage.values['nelo.device.seed'];
      expect(storedSeed, isNotNull);
      expect(storedSeed, isNotEmpty);

      // Subsequent call returns cached identity
      final identity2 = await service.getIdentity();
      expect(identity2.fingerprint, identity1.fingerprint);

      // Fresh service instance with the same storage retains the persistent seed
      final service2 = DeviceIdentityService(storage: storage);
      final identity3 = await service2.getIdentity();
      expect(identity3.fingerprint, identity1.fingerprint);
    });
  });
}
