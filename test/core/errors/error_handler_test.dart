import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roeya/core/errors/error_handler.dart';
import 'package:roeya/core/errors/exceptions.dart';
import 'package:roeya/core/errors/failures.dart';

void main() {
  test('verification outage is distinct from connectivity loss', () {
    final options = RequestOptions();
    final result = ErrorHandler.handle(
      DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: options,
          statusCode: 503,
          data: {'error_code': 'AUTH_UNAVAILABLE'},
        ),
      ),
    );
    expect((result as AuthFailure).code, 'AUTH_UNAVAILABLE');
  });

  test('preserves typed failures', () {
    const failure = Failure.cache(message: 'Cannot save');
    expect(ErrorHandler.handle(failure), same(failure));
  });

  test('failure collections remain unmodifiable', () {
    final server =
        Failure.server(message: 'Failed', details: ['detail']) as ServerFailure;
    final validation = Failure.validation(
      message: 'Invalid',
      fieldErrors: ['field'],
    ) as ValidationFailure;

    expect(() => server.details!.add('extra'), throwsUnsupportedError);
    expect(() => validation.fieldErrors.add('extra'), throwsUnsupportedError);
    expect(
      (const Failure.validation(
        message: 'Invalid',
      ) as ValidationFailure).fieldErrors,
      isEmpty,
    );
  });

  test('maps app exceptions', () {
    expect(
      ErrorHandler.handle(const ValidationException('Invalid')),
      isA<ValidationFailure>(),
    );
    expect(
      ErrorHandler.handle(const CacheException('Unavailable')),
      isA<CacheFailure>(),
    );
    expect(
      ErrorHandler.handle(const AuthException('Denied')),
      isA<AuthFailure>(),
    );
    expect(
      ErrorHandler.handle(const ServerException('Failed', statusCode: 502)),
      const Failure.server(message: 'Failed', statusCode: 502),
    );
  });

  for (final type in [
    DioExceptionType.connectionTimeout,
    DioExceptionType.receiveTimeout,
    DioExceptionType.sendTimeout,
    DioExceptionType.transformTimeout,
  ]) {
    test('maps $type to the typed timeout failure', () {
      expect(
        ErrorHandler.handle(
          DioException(requestOptions: RequestOptions(), type: type),
        ),
        const Failure.network(
          message: 'Request timed out. Please check your connection.',
        ),
      );
    });
  }

  for (final type in [
    DioExceptionType.connectionError,
    DioExceptionType.badCertificate,
  ]) {
    test('maps $type to network failure', () {
      expect(
        ErrorHandler.handle(
          DioException(requestOptions: RequestOptions(), type: type),
        ),
        isA<NetworkFailure>(),
      );
    });
  }

  test('cancellation has a separate type', () {
    expect(
      ErrorHandler.handle(
        DioException(
          requestOptions: RequestOptions(),
          type: DioExceptionType.cancel,
        ),
      ),
      isA<CancelledFailure>(),
    );
  });

  for (final status in [400, 401, 403, 422, 429, 500, 502]) {
    test('maps HTTP $status without exposing backend details', () {
      final options = RequestOptions();
      final failure = ErrorHandler.handle(
        DioException(
          requestOptions: options,
          type: DioExceptionType.badResponse,
          response: Response(
            requestOptions: options,
            statusCode: status,
            data: {'error': 'private provider response', 'details': 'secret'},
          ),
        ),
      );
      expect(failure.toString(), isNot(contains('secret')));
      expect(failure.toString(), isNot(contains('private provider')));
      if (status == 401 || status == 403) {
        expect(failure, isA<AuthFailure>());
      } else if (status == 400 || status == 422) {
        expect(failure, isA<ValidationFailure>());
      } else {
        expect((failure as ServerFailure).statusCode, status);
      }
    });
  }

  test('unknown exceptions never reveal their content', () {
    expect(
      ErrorHandler.handle(StateError('credential value')).toString(),
      isNot(contains('credential value')),
    );
  });

  test('maps Firebase auth codes without exposing SDK messages', () {
    final result = ErrorHandler.handle(
      FirebaseAuthException(code: 'other', message: 'sensitive content'),
    ) as AuthFailure;
    expect(result.code, 'other');
    expect(result.message, isNot(contains('sensitive content')));
  });
}
