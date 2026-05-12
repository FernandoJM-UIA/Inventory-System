import 'package:dio/dio.dart';
import '../config/app_config.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/error_interceptor.dart';
import 'interceptors/log_interceptor.dart';
import '../storage/token_storage.dart';

/// Main API Client for communicating with the Laravel backend.
class ApiClient {
  final Dio dio;

  ApiClient(TokenStorage tokenStorage)
      : dio = Dio(BaseOptions(
          baseUrl: AppConfig.baseUrl,
          headers: {
            'Accept': 'application/json',
          },
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
        )) {
    dio.interceptors.addAll([
      AuthInterceptor(tokenStorage),
      ApiLogInterceptor(),
      ErrorInterceptor(),
    ]);
  }
}
