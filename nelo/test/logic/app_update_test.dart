import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/models/app_update.dart';

/// Which builds may run.
///
/// The boundaries are the whole of it. Getting `build == minBuild` wrong locks
/// out the build that was just shipped, and getting the failure case wrong
/// turns a brief outage into every install blocking itself at once.
void main() {
  const update = AppUpdate(minBuild: 10, latestBuild: 20);

  group('the hard floor', () {
    test('blocks a build below it', () {
      expect(update.requirementFor(9), UpdateRequirement.required);
      expect(update.requirementFor(0), UpdateRequirement.required);
    });

    test('lets the floor itself through', () {
      // The floor is the oldest build that still works, not the oldest that
      // does not. Off by one here locks out the release it was set for.
      expect(update.requirementFor(10), isNot(UpdateRequirement.required));
    });

    test('blocks nobody when it is zero', () {
      // What an untouched server answers, and what a failed check falls back
      // to. Shipping this must change nothing until somebody raises it.
      const untouched = AppUpdate();

      expect(untouched.requirementFor(0), UpdateRequirement.none);
      expect(untouched.requirementFor(999), UpdateRequirement.none);
    });
  });

  group('the soft nudge', () {
    test('asks a build between the two', () {
      expect(update.requirementFor(10), UpdateRequirement.optional);
      expect(update.requirementFor(19), UpdateRequirement.optional);
    });

    test('says nothing at the newest build', () {
      expect(update.requirementFor(20), UpdateRequirement.none);
      expect(update.requirementFor(21), UpdateRequirement.none);
    });

    test('is skipped entirely when the server names no latest build', () {
      const floorOnly = AppUpdate(minBuild: 10);

      expect(floorOnly.requirementFor(11), UpdateRequirement.none);
    });
  });

  group('a failed check', () {
    test('blocks nothing', () {
      // The rule the whole design rests on. A gate that closed because a
      // request failed would lock out every install on the network at once,
      // and the people who could fix it would be behind the same gate.
      expect(AppUpdate.unknown.requirementFor(1), UpdateRequirement.none);
    });
  });

  group('the store link', () {
    test('accepts the two places an app can come from', () {
      for (final url in [
        'https://play.google.com/store/apps/details?id=ng.nelo.app',
        'https://apps.apple.com/ng/app/nelo/id123456789',
        'market://details?id=ng.nelo.app',
        'itms-apps://apps.apple.com/app/id123456789',
      ]) {
        expect(AppUpdate(storeUrl: url).hasStoreLink, isTrue, reason: url);
      }
    });

    test('refuses anywhere else', () {
      // This becomes a button on a screen nobody can dismiss. The server
      // validates it on write; this is the second lock on that door.
      for (final url in [
        'https://nelo-update.example.com/app.apk',
        'http://play.google.com/store/apps/details?id=ng.nelo.app',
        'https://play.google.com.evil.test/store',
        'javascript:alert(1)',
        '',
      ]) {
        expect(AppUpdate(storeUrl: url).hasStoreLink, isFalse, reason: url);
      }
    });

    test('treats a missing link as no link', () {
      // iOS today: no Apple Developer account, so there is nowhere to send
      // anybody and the gate must render without a button.
      expect(const AppUpdate().hasStoreLink, isFalse);
    });
  });

  group('reading the server', () {
    test('defaults to blocking nobody when fields are absent', () {
      final parsed = AppUpdate.fromJson(const {});

      expect(parsed.minBuild, 0);
      expect(parsed.requirementFor(1), UpdateRequirement.none);
    });

    test('carries the admin copy through', () {
      final parsed = AppUpdate.fromJson(const {
        'min_build': 12,
        'latest_build': 15,
        'latest_version': '1.4.0',
        'store_url': 'https://play.google.com/store/apps/details?id=ng.nelo.app',
        'title': 'Time to update',
        'message': 'We fixed the withdrawal screen.',
      });

      expect(parsed.minBuild, 12);
      expect(parsed.latestVersion, '1.4.0');
      expect(parsed.title, 'Time to update');
      expect(parsed.hasStoreLink, isTrue);
    });
  });
}
