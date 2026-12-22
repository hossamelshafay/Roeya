import '../models/style_prediction_response.dart';

import 'package:dio/dio.dart';

import '../../../../core/errors/error_handler.dart';
import '../../domain/entities/classification_failure.dart';

import 'package:roeya/core/network/dio_cancellation.dart';
import 'package:roeya/core/utils/request_cancellation.dart';
import 'package:injectable/injectable.dart';

import 'package:roeya/core/utils/image_payload.dart';
import 'package:roeya/features/classification/domain/entities/style_prediction.dart';
import 'package:roeya/features/classification/data/data_sources/classification_data_source.dart';
import 'package:roeya/features/classification/data/repos/classification_repo.dart';

@LazySingleton(as: ClassificationRepository)
class ClassificationRepositoryImp implements ClassificationRepository {
  const ClassificationRepositoryImp(this._source);
  final ClassificationDataSource _source;

  @override
  Future<StylePrediction> classify(
    ImagePayload image,
    RequestCancellation token,
  ) async {
    try {
      return StylePredictionResponse.parse(
        await _source.classify(image, token.toDioToken()),
      );
    } catch (error) {
      final body = error is DioException ? error.response?.data : null;
      final code = body is Map ? body['error_code'] : null;
      throw ClassificationFailure(
        ErrorHandler.handle(error),
        code: code is String
            ? code
            : error is FormatException
            ? 'STYLE_ANALYSIS_INVALID_RESPONSE'
            : null,
      );
    }
  }
}
