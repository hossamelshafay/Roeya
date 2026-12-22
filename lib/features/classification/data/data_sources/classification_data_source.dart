import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/network/dio_client.dart';
import '../../../../core/network/response_fields.dart';
import '../../../../core/utils/image_payload.dart';

@lazySingleton
class ClassificationDataSource {
  const ClassificationDataSource(this._client);
  final DioClient _client;

  Future<Map<String, dynamic>> classify(
    ImagePayload image,
    CancelToken token,
  ) async => jsonObject(
    (await _client.post<Object>(
      '/api/classify-style',
      data: {'image': image.toDataUri()},
      cancelToken: token,
      options: Options(receiveTimeout: const Duration(seconds: 90)),
    )).data,
  );
}
