import 'package:flutter_test/flutter_test.dart';
import 'package:quran/modules/app_update/data/models/m_app_store_release.dart';
import 'package:quran/modules/app_update/domain/entities/e_app_version.dart';

EAppVersion v(String raw) {
  final parsed = EAppVersion.tryParse(raw);
  if (parsed == null) throw ArgumentError('unparseable: $raw');
  return parsed;
}

void main() {
  group('EAppVersion', () {
    test('compares part by part, numerically', () {
      expect(v('1.0.10').isNewerThan(v('1.0.9')), isTrue);
      expect(v('1.1.0').isNewerThan(v('1.0.99')), isTrue);
      expect(v('2.0.0').isNewerThan(v('10.0.0')), isFalse);
      expect(v('1.0.1').isNewerThan(v('1.0.1')), isFalse);
    });

    test('missing parts count as zero', () {
      expect(v('1.2'), v('1.2.0'));
      expect(v('1.2').compareTo(v('1.2.0')), 0);
      expect(v('1.2.1').isNewerThan(v('1.2')), isTrue);
    });

    test('reads the numbers out of decorated strings', () {
      expect(v('1.0.2+6'), v('1.0.2'));
      expect(v('2.0.0-beta'), v('2.0.0'));
      expect(v('Version 17.4.1 (Build 21E236)'), v('17.4.1'));
    });

    test('rejects strings with no version', () {
      expect(EAppVersion.tryParse(null), isNull);
      expect(EAppVersion.tryParse(''), isNull);
      expect(EAppVersion.tryParse('beta'), isNull);
    });
  });

  group('MAppStoreRelease.fromLookup', () {
    test('reads the first result', () {
      final release = MAppStoreRelease.fromLookup({
        'resultCount': 1,
        'results': [
          {
            'version': '1.0.0',
            'currentVersionReleaseDate': '2026-12-04T05:37:16Z',
            'minimumOsVersion': '15.0',
          },
        ],
      });
      expect(release?.version, '1.0.0');
      expect(release?.releasedAt, DateTime.utc(2026, 12, 4, 5, 37, 16));
      expect(release?.minimumOsVersion, '15.0');
    });

    test('is null when the storefront has no such app', () {
      expect(MAppStoreRelease.fromLookup({'resultCount': 0, 'results': []}), isNull);
      expect(MAppStoreRelease.fromLookup({}), isNull);
      expect(
        MAppStoreRelease.fromLookup({
          'results': [
            {'version': ''},
          ],
        }),
        isNull,
      );
    });
  });

  group('MAppStoreRelease.supersedes', () {
    final released = DateTime.utc(2026, 12, 4, 12);
    const grace = Duration(hours: 24);
    final afterGrace = released.add(const Duration(hours: 25));

    MAppStoreRelease release({String version = '1.0.2', DateTime? at, String? minOs = '15.0'}) =>
        MAppStoreRelease(version: version, releasedAt: at ?? released, minimumOsVersion: minOs);

    bool supersedes(
      MAppStoreRelease r, {
      String installed = '1.0.1',
      String? os = 'Version 17.4.1 (Build 21E236)',
      DateTime? now,
    }) =>
        r.supersedes(
          installed: v(installed),
          osVersion: EAppVersion.tryParse(os),
          now: now ?? afterGrace,
          grace: grace,
        );

    test('a newer release past the grace period blocks', () {
      expect(supersedes(release()), isTrue);
    });

    test('the same or an older release never blocks', () {
      expect(supersedes(release(version: '1.0.1')), isFalse);
      expect(supersedes(release(version: '1.0.0')), isFalse);
      // A dev or TestFlight build ahead of the store.
      expect(supersedes(release(version: '1.0.1'), installed: '1.0.2'), isFalse);
    });

    test('a release inside the grace period does not block yet', () {
      expect(supersedes(release(), now: released.add(const Duration(hours: 23))), isFalse);
      expect(supersedes(release(), now: released.add(grace)), isTrue);
    });

    test('a release with no date does not block', () {
      const undated = MAppStoreRelease(version: '1.0.2', minimumOsVersion: '15.0');
      expect(supersedes(undated), isFalse);
    });

    test('a release this iOS cannot install does not block', () {
      expect(supersedes(release(minOs: '18.0'), os: 'Version 17.4.1 (Build 21E236)'), isFalse);
      expect(supersedes(release(minOs: '17.4'), os: 'Version 17.4 (Build 21E219)'), isTrue);
    });

    test('an unreadable OS version does not block when a minimum is set', () {
      expect(supersedes(release(), os: 'unknown'), isFalse);
      expect(supersedes(release(minOs: null), os: 'unknown'), isTrue);
    });
  });
}
