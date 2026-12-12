import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../constants/api_config.dart';
import '../interceptors/auth_interceptor.dart';
import '../services/token_storage_service.dart';

class DioClient {
  DioClient({required SessionStore store, required void Function() onExpired}) {
    dio = Dio(_options());
    refreshDio = Dio(_options());
    dio.interceptors.add(
      AuthInterceptor(
        dio: dio,
        refreshDio: refreshDio,
        store: store,
        onExpired: onExpired,
      ),
    );
    if (kDebugMode) {
      dio.interceptors.add(
        LogInterceptor(
          requestHeader: false,
          requestBody: false,
          responseHeader: false,
          responseBody: false,
          error: false,
          logPrint: (value) => debugPrint(value.toString()),
        ),
      );
    }
  }
  late final Dio dio;
  late final Dio refreshDio;
  static BaseOptions _options() => BaseOptions(
    baseUrl: ApiConfig.baseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 20),
    sendTimeout: const Duration(seconds: 15),
    contentType: Headers.jsonContentType,
    headers: {'Accept': 'application/json'},
  );
}
