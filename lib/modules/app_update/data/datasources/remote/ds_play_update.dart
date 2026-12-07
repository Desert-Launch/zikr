import 'package:in_app_update/in_app_update.dart';

/// Asks Google Play, through its in-app updates API, whether a newer build of
/// the app is available for this device.
///
/// Play answers only for an install it delivered: a debug or sideloaded build
/// gets a [PlatformException] ("app is not owned by any user"). It reports an
/// update only once it can be installed here — rollout, device and SDK level
/// all taken into account. Android only; lets exceptions bubble.
class DSPlayUpdate {
  Future<bool> isUpdateAvailable() async {
    final info = await InAppUpdate.checkForUpdate();
    return switch (info.updateAvailability) {
      UpdateAvailability.updateAvailable => true,
      // An update Play is already installing: still the old build running.
      UpdateAvailability.developerTriggeredUpdateInProgress => true,
      UpdateAvailability.updateNotAvailable || UpdateAvailability.unknown => false,
    };
  }
}
