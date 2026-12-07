import 'package:dartz/dartz.dart';
import 'package:quran/core/errors/failure.dart';
import 'package:quran/modules/app_update/domain/entities/e_app_update.dart';

abstract class RAppUpdate {
  /// Asks this platform's store whether a newer build of the app is out and
  /// installable on this device. Network-dependent; a [Failure] means the
  /// answer is unknown (offline, store unreachable, an install that didn't
  /// come from Play), and callers must not block the app on it.
  Future<Either<Failure, EAppUpdate>> checkForUpdate();
}
