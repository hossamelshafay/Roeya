import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:roeya/core/constants/api_constants.dart';
import 'package:roeya/core/errors/error_handler.dart';
import 'package:roeya/core/network/api_health.dart';
import 'package:roeya/core/network/dio_cancellation.dart';
import 'package:roeya/core/network/dio_client.dart';
import 'package:roeya/core/utils/result.dart';
import 'package:roeya/core/utils/request_cancellation.dart';

/// Explicit diagnostic; never calls a model or runs automatically at startup.
@lazySingleton
class HealthService {
  const HealthService(this._client);

  final DioClient _client;

  ResultFuture<ApiHealth> check({RequestCancellation? cancellation}) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        ApiConstants.health,
        cancelToken: cancellation?.toDioToken(),
        options: Options(receiveTimeout: const Duration(seconds: 15)),
      );
      return Right(ApiHealth.fromJson(response.data ?? const {}));
    } catch (error) {
      return Left(ErrorHandler.handle(error));
    }
  }
}
