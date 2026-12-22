/// Base exception for all data-layer errors.
sealed class AppException implements Exception {
  const AppException(this.message, {this.statusCode, this.details});

  final String message;
  final int? statusCode;
  final Object? details;

  @override
  String toString() =>
      '$runtimeType(message: $message, statusCode: $statusCode)';
}

final class ServerException extends AppException {
  const ServerException(super.message, {super.statusCode, super.details});
}

final class NetworkException extends AppException {
  const NetworkException(super.message, {super.details});
}

final class CacheException extends AppException {
  const CacheException(super.message, {super.details});
}

final class AuthException extends AppException {
  const AuthException(super.message, {this.code, super.details});

  final String? code;
}

final class ValidationException extends AppException {
  const ValidationException(super.message, {this.fieldErrors = const []});

  final List<String> fieldErrors;
}
