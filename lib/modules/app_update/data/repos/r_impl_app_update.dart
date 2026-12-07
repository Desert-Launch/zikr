import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:quran/core/errors/failure.dart';
import 'package:quran/core/services/config/app_config.dart';
import 'package:quran/core/utils/helper/error_helper.dart';
import 'package:quran/modules/app_update/data/datasources/local/ds_local_app_info.dart';
import 'package:quran/modules/app_update/data/datasources/remote/ds_play_update.dart';
import 'package:quran/modules/app_update/data/datasources/remote/ds_remote_app_store.dart';
import 'package:quran/modules/app_update/domain/entities/e_app_update.dart';
import 'package:quran/modules/app_update/domain/entities/e_app_version.dart';
import 'package:quran/modules/app_update/domain/repos/r_app_update.dart';

class RImplAppUpdate implements RAppUpdate {
  RImplAppUpdate({
    required DSRemoteAppStore appStore,
    required DSPlayUpdate play,
    required DSLocalAppInfo appInfo,
  })  : _appStore = appStore,
        _play = play,
        _appInfo = appInfo;

  final DSRemoteAppStore _appStore;
  final DSPlayUpdate _play;
  final DSLocalAppInfo _appInfo;

  @override
  Future<Either<Failure, EAppUpdate>> checkForUpdate() async {
    try {
      final installed = await _appInfo.installedVersion();
      if (Platform.isIOS) return await _checkAppStore(installed);
      if (Platform.isAndroid) return Right(await _checkPlay(installed));
      return Left(Failure.unexpectedFailure(message: 'No store to check on ${Platform.operatingSystem}'));
    } on DioException catch (e) {
      return Left(_failureFromDio(e));
    } on PlatformException catch (e) {
      // Play's in-app updates API refuses installs it didn't deliver.
      return Left(Failure.unexpectedFailure(message: 'Play update check: ${e.code} ${e.message ?? ''}'));
    } catch (e, st) {
      ErrorHelper.printDebugError(name: 'RImplAppUpdate.checkForUpdate', error: e, stackTrace: st);
      return Left(Failure.unexpectedFailure(message: e.toString()));
    }
  }

  Future<Either<Failure, EAppUpdate>> _checkAppStore(String installed) async {
    // The id is global, but a storefront that doesn't sell the app returns no
    // result — so the device's own region first, then the default (US) one.
    final region = _appInfo.regionCode;
    final release = (region == null ? null : await _appStore.lookup(country: region)) ??
        await _appStore.lookup();
    if (release == null) {
      return Left(Failure.notFoundFailure(message: 'App ${AppConfig.appStoreId} not found in the App Store lookup'));
    }
    final installedVersion = EAppVersion.tryParse(installed);
    final isRequired = installedVersion != null &&
        release.supersedes(
          installed: installedVersion,
          osVersion: EAppVersion.tryParse(_appInfo.osVersion),
          now: DateTime.now(),
          grace: AppConfig.forceUpdateIosGrace,
        );
    return Right(EAppUpdate(
      isRequired: isRequired,
      storeUrl: AppConfig.appStoreUrl,
      installedVersion: installed,
      storeVersion: release.version,
    ));
  }

  Future<EAppUpdate> _checkPlay(String installed) async => EAppUpdate(
        isRequired: await _play.isUpdateAvailable(),
        storeUrl: AppConfig.playStoreUrl,
        installedVersion: installed,
      );

  Failure _failureFromDio(DioException e) {
    final msg = e.message ?? 'Network error';
    final code = e.response?.statusCode;
    if (code != null && code >= 500) {
      return Failure.serverFailure(message: msg, statusCode: code);
    }
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return Failure.networkFailure(message: msg);
    }
    return Failure.unexpectedFailure(message: msg);
  }
}
