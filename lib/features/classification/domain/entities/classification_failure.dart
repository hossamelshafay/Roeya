import '../../../../core/errors/failures.dart';

final class ClassificationFailure implements Exception {
  const ClassificationFailure(this.failure, {this.code});

  final Failure failure;
  final String? code;
}
