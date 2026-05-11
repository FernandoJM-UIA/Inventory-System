import 'dart:convert';
import 'dart:developer' as developer;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Simple development logger for API transactions.
class ApiLogInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (kDebugMode) {
      developer.log('--- API REQUEST ---', name: 'NETWORK');
      developer.log('${options.method} ${options.uri}', name: 'NETWORK');
      
      if (options.data != null) {
        if (options.data is FormData) {
          final formData = options.data as FormData;
          final fields = <String, dynamic>{};
          
          for (var element in formData.fields) {
            fields[element.key] = element.value;
          }
          
          final files = <String, String>{};
          for (var element in formData.files) {
            final file = element.value;
            files[element.key] = '${file.filename} (${file.length} bytes, ${file.contentType})';
          }
          
          developer.log('Body (FormData): Fields: $fields, Files: $files', name: 'NETWORK');
        } else {
          try {
            developer.log('Body: ${jsonEncode(options.data)}', name: 'NETWORK');
          } catch (e) {
            developer.log('Body (Not JSON): ${options.data}', name: 'NETWORK');
          }
        }
      }
    }
    return handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (kDebugMode) {
      developer.log('--- API RESPONSE ---', name: 'NETWORK');
      developer.log('Status: ${response.statusCode}', name: 'NETWORK');
      developer.log('Data: ${jsonEncode(response.data)}', name: 'NETWORK');
    }
    return handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (kDebugMode) {
      developer.log('--- API ERROR ---', name: 'NETWORK');
      developer.log('Status: ${err.response?.statusCode}', name: 'NETWORK');
      developer.log('Message: ${err.message}', name: 'NETWORK');
      if (err.response?.data != null) {
         developer.log('Error Data: ${jsonEncode(err.response?.data)}', name: 'NETWORK');
      }
    }
    return handler.next(err);
  }
}
