import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:quran/core/services/config/app_config.dart';
import 'package:quran/core/services/network/end_points.dart';
import 'package:quran/modules/app_update/data/models/m_app_store_release.dart';

/// Reads the app's current App Store release from Apple's public lookup API —
/// free, no key.
///
/// Uses its OWN [Dio] (not the shared [BaseDio]) so the app's Authorization
/// header and mock interceptor never touch a third-party host. Apple answers
/// with a `text/javascript` content type, which Dio won't decode as JSON, so
/// the body is fetched as text and decoded here. Lets exceptions bubble; the
/// repo converts them to Failures.
class DSRemoteAppStore {
  DSRemoteAppStore()
      : _dio = Dio(BaseOptions(
          baseUrl: EndPoints.appStoreLookupBase,
          connectTimeout: const Duration(milliseconds: AppConfig.connectTimeoutMs),
          receiveTimeout: const Duration(milliseconds: AppConfig.receiveTimeoutMs),
          responseType: ResponseType.plain,
        ));

  final Dio _dio;

  /// The release in the [country] storefront (ISO 3166-1 alpha-2), or in the
  /// US one when null. Null when that storefront doesn't sell the app.
  Future<MAppStoreRelease?> lookup({String? country}) async {
    final res = await _dio.get<String>(
      EndPoints.appStoreLookup,
      queryParameters: {
        'id': AppConfig.appStoreId,
        if (country != null) 'country': country.toLowerCase(),
      },
    );
    final body = jsonDecode(res.data ?? '');
    if (body is! Map<String, dynamic>) {
      throw const FormatException('App Store lookup did not return an object');
    }
    return MAppStoreRelease.fromLookup(body);
  }
}
