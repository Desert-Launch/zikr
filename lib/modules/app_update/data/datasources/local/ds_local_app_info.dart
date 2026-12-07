import 'dart:io';
import 'dart:ui';

import 'package:package_info_plus/package_info_plus.dart';

/// What the force-update check needs to know about this install and device.
class DSLocalAppInfo {
  /// The running build's version name, e.g. "1.0.1".
  Future<String> installedVersion() async =>
      (await PackageInfo.fromPlatform()).version;

  /// The OS's own version string, e.g. "Version 17.4.1 (Build 21E236)" on iOS.
  String get osVersion => Platform.operatingSystemVersion;

  /// The device's region from its preferred locale, e.g. "SA" — null when the
  /// locale names no region.
  String? get regionCode => PlatformDispatcher.instance.locale.countryCode;
}
