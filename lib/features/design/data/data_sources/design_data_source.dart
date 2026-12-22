import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/response_fields.dart';

@lazySingleton
class DesignDataSource {
  const DesignDataSource(this._client);
  final DioClient _client;

  Future<Map<String, dynamic>> generate(
    Map<String, Object> payload,
    CancelToken token,
  ) async => jsonObject(
    (await _client.post<Object>(
      ApiConstants.generateDesign,
      data: payload,
      cancelToken: token,
    )).data,
  );
}
