import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roeya/core/constants/api_constants.dart';
import 'package:roeya/core/network/dio_client.dart';
import 'package:roeya/core/services/local_storage_service.dart';
import 'package:roeya/features/furniture/data/data_sources/furniture_data_source.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Adapter implements HttpClientAdapter {
  RequestOptions? request;
  int calls = 0;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    calls++;
    return ResponseBody.fromString(
      '{}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DioClient client;
  late FurnitureDataSource source;
  late _Adapter adapter;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    client = DioClient(
      LocalStorageService(await SharedPreferences.getInstance()),
    );
    adapter = _Adapter();
    client.client.httpClientAdapter = adapter;
    source = FurnitureDataSource(client);
  });
  tearDown(() => client.dispose());

  test(
    'visual paging/class override use the original endpoint and wire keys',
    () async {
      final token = CancelToken();
      await source.visualSearch(
        Uint8List.fromList([1, 2, 3]),
        'image/png',
        token,
        offset: 6,
        selectedClass: 'sofas_armchairs',
      );
      expect(adapter.request!.path, ApiConstants.furnitureVisualSearch);
      expect(adapter.request!.method, 'POST');
      expect(adapter.request!.data, {
        'image_data_uri': 'data:image/png;base64,AQID',
        'offset': 6,
        'limit': 6,
        'selected_class': 'sofas_armchairs',
      });
      expect(adapter.request!.cancelToken, same(token));
    },
  );

  test(
    'product IDs keep leading zeros and use the existing details API',
    () async {
      await source.product('00123456', CancelToken());
      expect(adapter.request!.path, ApiConstants.furnitureProduct('00123456'));
      expect(adapter.request!.method, 'GET');
    },
  );

  test('cancelled visual search never reaches transport', () async {
    await expectLater(
      source.visualSearch(Uint8List(0), 'image/png', CancelToken()..cancel()),
      throwsA(isA<DioException>()),
    );
    expect(adapter.calls, 0);
  });
}
