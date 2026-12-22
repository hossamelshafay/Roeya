import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:roeya/core/errors/exceptions.dart';
import 'package:roeya/core/errors/failures.dart';

/// Centralized mapper converting exceptions into typed domain [Failure]s.
abstract final class ErrorHandler {
  static Failure handle(Object error) {
    if (error is Failure) return error;
    if (error is AppException) return _mapAppException(error);
    if (error is DioException) return _mapDioException(error);
    if (error is FirebaseAuthException) return _mapFirebaseAuthException(error);
    if (error is FirebaseException) {
      return const Failure.server(message: 'Firebase service is unavailable.');
    }
    return const Failure.unknown(message: 'An unexpected error occurred.');
  }

  static Failure _mapAppException(AppException error) {
    return switch (error) {
      ServerException(:final message, :final statusCode) => Failure.server(
        message: message,
        statusCode: statusCode,
      ),
      NetworkException(:final message) => Failure.network(message: message),
      CacheException(:final message) => Failure.cache(message: message),
      AuthException(:final message, :final code) => Failure.auth(
        message: message,
        code: code,
      ),
      ValidationException(:final message, :final fieldErrors) =>
        Failure.validation(message: message, fieldErrors: fieldErrors),
    };
  }

  static Failure _mapDioException(DioException error) {
    if (error.error case final AppException cause) {
      return _mapAppException(cause);
    }
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const Failure.network(
          message: 'Request timed out. Please check your connection.',
        );
      case DioExceptionType.connectionError:
        return const Failure.network(
          message:
              'Unable to reach the server. Check your internet connection.',
        );
      case DioExceptionType.cancel:
        return const Failure.cancelled(message: 'Request was cancelled.');
      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        final data = error.response?.data;
        final code = data is Map ? data['error_code'] : null;
        if (statusCode == 503 && code == 'AUTH_UNAVAILABLE') {
          return const Failure.auth(
            message: 'Authentication service unavailable.',
            code: 'AUTH_UNAVAILABLE',
          );
        }
        if (statusCode == 403 && code == 'VERIFICATION_REQUIRED') {
          return const Failure.auth(
            message: 'Verify your account.',
            code: 'VERIFICATION_REQUIRED',
          );
        }
        if (statusCode == 401 || statusCode == 403) {
          return const Failure.auth(message: 'Access denied.');
        }
        if (statusCode == 400 || statusCode == 422) {
          return const Failure.validation(message: 'Invalid request.');
        }
        // Backend details can contain provider credentials or uploaded data.
        return Failure.server(
          message: 'The server could not complete the request.',
          statusCode: statusCode,
        );
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return const Failure.network(
          message: 'The network request could not be completed.',
        );
    }
  }

  static Failure _mapFirebaseAuthException(FirebaseAuthException error) {
    final message = switch (error.code) {
      'user-not-found' => 'No account found with this email.',
      'wrong-password' || 'invalid-credential' => 'Invalid email or password.',
      'email-already-in-use' => 'An account already exists with this email.',
      'weak-password' => 'Password is too weak.',
      'invalid-email' => 'Invalid email address.',
      'network-request-failed' => 'Network error during authentication.',
      _ => 'Authentication failed.',
    };
    return Failure.auth(message: message, code: error.code);
  }
}
