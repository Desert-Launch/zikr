import 'package:quran/modules/app_update/domain/entities/e_app_version.dart';

/// The app's current release as Apple's lookup API reports it (`results[0]`).
class MAppStoreRelease {
  const MAppStoreRelease({
    required this.version,
    this.releasedAt,
    this.minimumOsVersion,
  });

  /// The release's version name, e.g. "1.0.2".
  final String version;

  /// When this version went live (`currentVersionReleaseDate`).
  final DateTime? releasedAt;

  /// The oldest iOS that can install it, e.g. "15.0".
  final String? minimumOsVersion;

  /// The first result of a lookup response, or null when the storefront asked
  /// has no such app (`resultCount: 0`).
  static MAppStoreRelease? fromLookup(Map<String, dynamic> json) {
    final results = json['results'];
    if (results is! List || results.isEmpty) return null;
    final first = results.first;
    if (first is! Map) return null;
    final version = first['version'];
    if (version is! String || version.isEmpty) return null;
    final releasedAt = first['currentVersionReleaseDate'];
    final minimumOs = first['minimumOsVersion'];
    return MAppStoreRelease(
      version: version,
      releasedAt: releasedAt is String ? DateTime.tryParse(releasedAt) : null,
      minimumOsVersion: minimumOs is String ? minimumOs : null,
    );
  }

  /// Whether this release must replace the [installed] build.
  ///
  /// Every doubt resolves to "no": blocking a user who has no update to
  /// install would lock them out of the app for good. So it blocks only when
  /// the release is newer, has been out for [grace] (the App Store app can
  /// lag the lookup API), and can be installed on a device running
  /// [osVersion] — an update that needs a newer iOS than the device has is
  /// one the user can never take.
  bool supersedes({
    required EAppVersion installed,
    required EAppVersion? osVersion,
    required DateTime now,
    required Duration grace,
  }) {
    final store = EAppVersion.tryParse(version);
    if (store == null || !store.isNewerThan(installed)) return false;

    final released = releasedAt;
    if (released == null || now.difference(released) < grace) return false;

    final minimumOs = EAppVersion.tryParse(minimumOsVersion);
    if (minimumOs == null) return true;
    if (osVersion == null) return false;
    return osVersion.compareTo(minimumOs) >= 0;
  }
}
