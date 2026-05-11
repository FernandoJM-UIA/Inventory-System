import 'package:dio/dio.dart';
import '../exceptions/api_exception.dart';

/// Interceptor that converts ALL Dio errors into domain-specific exceptions.
class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final response = err.response;

    if (response != null) {
      final statusCode = response.statusCode ?? 0;
      final data = response.data;
      
      // 📝 Log full response body for debugging
      print('DIO_ERROR [${response.statusCode}] -> ${response.requestOptions.path}');
      print('RESPONSE_BODY: $data');

      String message = 'Unexpected error occurred';
      Map<String, List<String>> errors = {};

      // 🔍 Parse Laravel-style response safely
      if (data is Map<String, dynamic>) {
        // Safe extraction with fallback
        message = data['message']?.toString() ?? message;

        if (data['errors'] != null && data['errors'] is Map) {
          final rawErrors = data['errors'] as Map<dynamic, dynamic>;

          errors = rawErrors.map((key, value) {
            if (value is List) {
              return MapEntry(
                key.toString(),
                value.map((e) => e.toString()).toList(),
              );
            }
            return MapEntry(key.toString(), [value.toString()]);
          });
        }
      } else {
        // Handle HTML or text responses (common for 500 or 413)
        print('NON_JSON_RESPONSE: $data');
        if (statusCode == 413) {
           message = 'The photo is too large to upload.';
        } else if (statusCode >= 500) {
           message = 'Server error. Please check storage permissions on backend.';
        }
      }

      // 🎯 Map HTTP status → domain exception
      Exception customException;

      switch (statusCode) {
        case 401:
          customException = UnauthorizedException(message);
          break;

        case 403:
          customException = ForbiddenException(message);
          break;

        case 404:
          customException = NotFoundException(message);
          break;

        case 409:
          customException = ConflictException(message);
          break;

        case 422:
          customException = ValidationException(message, errors);
          break;

        case 413:
          customException = ApiException(
            'The photo is too large to upload. Please try a smaller image or reduce quality.',
            statusCode: 413,
          );
          break;
        
        case 500:
        case 502:
        case 503:
          customException = ApiException(
            'Server error. Please try again later.',
            statusCode: statusCode,
          );
          break;

        default:
          customException = ApiException(
            message,
            statusCode: statusCode,
          );
      }

      // 🔥 CRITICAL: Replace Dio error completely
      return handler.reject(
        DioException(
          requestOptions: err.requestOptions,
          response: response,
          error: customException,
          type: DioExceptionType.unknown, // <- prevents "bad response" noise
        ),
      );
    }

    // =========================
    // 🌐 NETWORK ERRORS (NO RESPONSE)
    // =========================

    // ⏱ Timeout
    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.sendTimeout) {
      return handler.reject(
        DioException(
          requestOptions: err.requestOptions,
          error: ApiException(
            'The request timed out. Please check your internet connection and try again.',
            statusCode: 0,
          ),
          type: DioExceptionType.unknown,
        ),
      );
    }

    // 📡 No internet / DNS / socket
    if (err.type == DioExceptionType.connectionError) {
      return handler.reject(
        DioException(
          requestOptions: err.requestOptions,
          error: ApiException(
            'Unable to connect to the server. Please ensure the backend is running and reachable.',
            statusCode: 0,
          ),
          type: DioExceptionType.unknown,
        ),
      );
    }

    // ❓ Unknown fallback (still normalize)
    String errorMessage = err.message ?? 'An unexpected network error occurred.';
    
    // Catch common Dart/Dio internal errors and make them readable
    if (errorMessage.contains('JsonUnsupportedObjectError') || 
        errorMessage.contains('encodable object failed')) {
      errorMessage = 'Internal Request Error: Failed to serialize multipart data.';
    }

    return handler.reject(
      DioException(
        requestOptions: err.requestOptions,
        error: ApiException(
          errorMessage,
          statusCode: 0,
        ),
        type: DioExceptionType.unknown,
      ),
    );
  }
}