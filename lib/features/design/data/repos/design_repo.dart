import 'package:roeya/core/utils/request_cancellation.dart';

import 'package:roeya/features/design/domain/entities/design_input.dart';
import 'package:roeya/features/design/domain/entities/design_result.dart';

abstract interface class DesignRepository {
  Future<DesignResult> generate(DesignInput input, RequestCancellation token);
}
