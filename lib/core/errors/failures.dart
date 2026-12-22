import 'package:freezed_annotation/freezed_annotation.dart';

part 'failures.freezed.dart';

/// Domain-level failure union returned via `Either<Failure, T>`.
@freezed
sealed class Failure with _$Failure {
  const factory Failure.server({
    required String message,
    int? statusCode,
    List<String>? details,
  }) = ServerFailure;

  const factory Failure.network({required String message}) = NetworkFailure;

  const factory Failure.cancelled({required String message}) = CancelledFailure;

  const factory Failure.cache({required String message}) = CacheFailure;

  const factory Failure.auth({required String message, String? code}) =
      AuthFailure;

  const factory Failure.validation({
    required String message,
    @Default(<String>[]) List<String> fieldErrors,
  }) = ValidationFailure;

  const factory Failure.unknown({required String message}) = UnknownFailure;
}
