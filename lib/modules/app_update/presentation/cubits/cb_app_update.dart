import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/core/services/config/app_config.dart';
import 'package:quran/core/services/logging/app_logger.dart';
import 'package:quran/modules/app_update/domain/entities/e_app_update.dart';
import 'package:quran/modules/app_update/domain/usecases/uc_check_app_update.dart';
import 'package:quran/modules/app_update/presentation/cubits/s_app_update.dart';

/// App-wide force update: asks the store whether a newer build is out and,
/// when it is, holds the app behind [WForceUpdateGate] until the user updates.
///
/// Fails open — a check that can't get an answer (offline, store down, a
/// build Play didn't install) never blocks. Once blocked it stays blocked for
/// the life of the process: installing the update replaces the process, so
/// there is nothing to re-check.
class CBAppUpdate extends Cubit<SAppUpdate> {
  CBAppUpdate(this._check) : super(const SAppUpdate());
  final UCCheckAppUpdate _check;

  static const String _tag = 'CBAppUpdate';

  /// After a check that got an answer, resumes within this window skip the
  /// network. A failed check isn't stamped, so the next resume retries.
  static const Duration _recheckAfter = Duration(hours: 6);

  DateTime? _lastAnsweredAt;
  bool _checking = false;

  /// Call on cold start and on every resume; it throttles itself.
  Future<void> check() async {
    if (kDebugMode && AppConfig.forceUpdatePreview) return _preview();
    if (kDebugMode && !AppConfig.forceUpdateInDebug) return;
    if (state.blockingUpdate != null || _checking) return;
    final last = _lastAnsweredAt;
    if (last != null && DateTime.now().difference(last) < _recheckAfter) return;

    _checking = true;
    try {
      final result = await _check();
      result.fold(
        (failure) => AppLogger.warning('Update check failed, not blocking: ${failure.message}', tag: _tag),
        (update) {
          _lastAnsweredAt = DateTime.now();
          if (!update.isRequired) return;
          AppLogger.info(
            'Update required: ${update.installedVersion} → ${update.storeVersion ?? 'newer Play build'}',
            tag: _tag,
          );
          emit(SAppUpdate(blockingUpdate: update));
        },
      );
    } finally {
      _checking = false;
    }
  }

  void _preview() {
    final isIOS = defaultTargetPlatform == TargetPlatform.iOS;
    emit(SAppUpdate(
      blockingUpdate: EAppUpdate(
        isRequired: true,
        storeUrl: isIOS ? AppConfig.appStoreUrl : AppConfig.playStoreUrl,
        installedVersion: '1.0.1',
        storeVersion: isIOS ? '1.0.2' : null,
      ),
    ));
  }
}
