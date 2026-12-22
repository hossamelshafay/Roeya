import 'package:roeya/core/utils/request_cancellation.dart';

import 'package:roeya/core/utils/image_payload.dart';
import 'package:roeya/features/classification/domain/entities/style_prediction.dart';

abstract interface class ClassificationRepository {
  Future<StylePrediction> classify(
    ImagePayload image,
    RequestCancellation token,
  );
}
