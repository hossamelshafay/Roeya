import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roeya/core/constants/api_constants.dart';
import 'package:roeya/core/errors/failures.dart';
import 'package:roeya/core/network/dio_client.dart';
import 'package:roeya/core/network/health_service.dart';
import 'package:roeya/core/services/local_storage_service.dart';
import 'package:roeya/core/utils/request_cancellation.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DioClient client;
  late LocalStorageService storage;
  late _Adapter adapter;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = LocalStorageService(await SharedPreferences.getInstance());
    client = DioClient(storage);
    adapter = _Adapter();
    client.client.httpClientAdapter = adapter;
  });
  tearDown(() => client.dispose());

  test('debug devices resolve a single origin before starting requests', () {
    addTearDown(() => ApiConstants.configureDebugDevice(emulator: true));
    const configured = String.fromEnvironment('ROEYA_API_BASE_URL');
    for (final emulator in [true, false]) {
      ApiConstants.configureDebugDevice(emulator: emulator);
      final url = configured.isNotEmpty
          ? configured
          : emulator
          ? 'http://10.0.2.2:5000'
          : 'http://192.168.1.9:5000';
      expect(ApiConstants.baseUrl, url);
      expect(
        ApiConstants.furnitureImageUrl('images-us/a.jpg'),
        startsWith('$url/'),
      );
    }
  });

  test('uses current locale and decodes health JSON', () async {
    await storage.setLocaleCode('ar');
    final result = await HealthService(client).check();
    expect(result.isRight(), isTrue);
    result.fold(
      (_) => fail('Expected health response'),
      (health) => expect(health.isHealthy, isTrue),
    );
    expect(adapter.request?.headers['Accept-Language'], 'ar');
    expect(adapter.request?.path, ApiConstants.health);
    expect(adapter.request?.followRedirects, isFalse);
  });

  test('forwards query and POST bodies without logging or retries', () async {
    await client.post<Map<String, dynamic>>(
      '/example',
      data: {'project_name': 'Room'},
      queryParameters: {'page': 2},
    );
    expect(adapter.request?.data, {'project_name': 'Room'});
    expect(adapter.request?.queryParameters, {'page': 2});
    expect(adapter.calls, 1);
  });

  test('blocks absolute requests to other origins before adapter', () async {
    await expectLater(
      client.get<Object>('https://untrusted.invalid/data'),
      throwsA(isA<DioException>()),
    );
    expect(adapter.calls, 0);
  });

  test('invalid JSON maps to a failure', () async {
    adapter.body = '{"unexpected":true}';
    final result = await HealthService(client).check();
    expect(result.isLeft(), isTrue);
  });

  test('cancellation reaches the failure boundary', () async {
    final cancellation = RequestCancellation()..cancel();
    final result = await HealthService(client)
        .check(cancellation: cancellation);
    result.fold(
      (failure) => expect(failure, isA<CancelledFailure>()),
      (_) => fail('Expected cancellation'),
    );
    expect(adapter.calls, 0);
  });

  test('normalizes only backend product-image paths', () {
    expect(
      ApiConstants.furnitureImageUrl('/furniture/images/images-us/a.jpg'),
      endsWith('/furniture/images/images-us/a.jpg'),
    );
    expect(
      ApiConstants.furnitureImageUrl('images-us/a.jpg'),
      endsWith('/furniture/images/images-us/a.jpg'),
    );
    for (final path in [
      'https://example.com/a.jpg',
      '../private.jpg',
      'images-us/%2e%2e/private.jpg',
      'images-us/nested/../private.jpg',
      'images-us/%2E./private.jpg',
      'images-us/%2e/private.jpg',
      'images-us/%2f../private.jpg',
      'images-us/%5c../private.jpg',
      'images-us/bad%escape.jpg',
      'other/a.jpg',
    ]) {
      expect(() => ApiConstants.furnitureImageUrl(path), throwsArgumentError);
    }
  });

  test(
    'preserves valid encoded product-image filenames without double encoding',
    () {
      const path = 'images-us/chair%20oak%2Bwhite%23detail%25.jpg';
      expect(
        ApiConstants.furnitureImageUrl(path),
        '${ApiConstants.baseUrl}/furniture/images/$path',
      );
      expect(
        ApiConstants.furnitureImageUrl('/furniture/images/$path'),
        ApiConstants.furnitureImageUrl(path),
      );
    },
  );
}

class _Adapter implements HttpClientAdapter {
  RequestOptions? request;
  int calls = 0;
  String body = '{"status":"ok"}';

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    request = options;
    return ResponseBody.fromString(
      body,
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
