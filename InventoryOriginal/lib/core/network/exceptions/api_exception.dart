/// Base class for all API-related exceptions.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => 'ApiException: $message (Status: $statusCode)';
}

/// Thrown when the user is not authenticated (401).
class UnauthorizedException extends ApiException {
  UnauthorizedException(String message) : super(message, statusCode: 401);
}

/// Thrown when the user does not have permission for an action (403).
class ForbiddenException extends ApiException {
  ForbiddenException(String message) : super(message, statusCode: 403);
}

/// Thrown when a resource is not found (404).
class NotFoundException extends ApiException {
  NotFoundException(String message) : super(message, statusCode: 404);
}

/// Thrown for validation errors (422).
class ValidationException extends ApiException {
  final Map<String, List<String>> errors;

  ValidationException(String message, this.errors) : super(message, statusCode: 422);
}

/// Thrown for data conflicts (409).
class ConflictException extends ApiException {
  ConflictException(String message) : super(message, statusCode: 409);
}
