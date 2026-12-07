import 'package:equatable/equatable.dart';

/// The outcome of a force-update check.
class EAppUpdate extends Equatable {
  const EAppUpdate({
    required this.isRequired,
    required this.storeUrl,
    required this.installedVersion,
    this.storeVersion,
  });

  /// True when the store has a newer build this device can install, so the
  /// app must be updated before it can be used.
  final bool isRequired;

  /// This platform's store listing for the app.
  final String storeUrl;

  /// The running build's version name, e.g. "1.0.1".
  final String installedVersion;

  /// The store's version name. Null on Android: Play reports only that an
  /// update exists and its version code, not its name.
  final String? storeVersion;

  @override
  List<Object?> get props => [isRequired, storeUrl, installedVersion, storeVersion];
}
