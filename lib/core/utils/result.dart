import 'package:dartz/dartz.dart';
import 'package:roeya/core/errors/failures.dart';

/// Standard async return type for repositories and use cases.
typedef ResultFuture<T> = Future<Either<Failure, T>>;

/// Standard void async return type for repositories and use cases.
typedef ResultVoid = Future<Either<Failure, Unit>>;
