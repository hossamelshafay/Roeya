import 'package:roeya/core/network/dio_cancellation.dart';
import 'package:roeya/core/utils/request_cancellation.dart';
import 'package:injectable/injectable.dart';

import 'package:roeya/features/design/domain/entities/design_input.dart';
import 'package:roeya/features/design/domain/entities/design_result.dart';
import 'package:roeya/features/design/data/models/design_response.dart';
import 'package:roeya/features/design/data/data_sources/design_data_source.dart';
import 'package:roeya/features/design/data/repos/design_repo.dart';

@LazySingleton(as: DesignRepository)
class DesignRepositoryImp implements DesignRepository {
  const DesignRepositoryImp(this._source);
  final DesignDataSource _source;

  @override
  Future<DesignResult> generate(
    DesignInput input,
    RequestCancellation token,
  ) async {
    return DesignResponse.parse(
      await _source.generate(input.toJson(), token.toDioToken()),
    );
  }
}
