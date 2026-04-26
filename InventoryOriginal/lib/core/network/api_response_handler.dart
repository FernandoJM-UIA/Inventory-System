import 'exceptions/api_exception.dart';

/// Helper to unwrap the standard Laravel response envelope.
class ApiResponseHandler {
  /// Unwraps {"success": true, "data": ...} and returns only the data.
  /// Throws [ApiException] if success is false.
  static dynamic unwrap(dynamic response) {
    if (response is Map) {
      final success = response['success'] ?? false;
      final data = response['data'];
      final message = response['message'] ?? 'Unknown error';

      if (success) {
        return data;
      } else {
        throw ApiException(message);
      }
    }
    return response;
  }
}
