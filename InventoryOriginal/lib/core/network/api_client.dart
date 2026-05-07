import 'package:dio/dio.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/error_interceptor.dart';
import 'interceptors/log_interceptor.dart';
import '../storage/token_storage.dart';

/// Main API Client for communicating with the Laravel backend.
class ApiClient {
  final Dio dio;

  ApiClient(TokenStorage tokenStorage)
      : dio = Dio(BaseOptions(
          baseUrl: 'http://192.168.68.152:8000/api',
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        )) {
    dio.interceptors.addAll([
      AuthInterceptor(tokenStorage),
      ApiLogInterceptor(),
      ErrorInterceptor(),
    ]);
  }
}
