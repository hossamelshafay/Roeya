import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roeya/core/network/dio_client.dart';
import 'package:roeya/core/network/health_service.dart';
import 'package:roeya/core/services/local_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RealSockets extends HttpOverrides {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'server check decodes the live Flask health response through Dio',
    () async {
      SharedPreferences.setMockInitialValues({});
      final client = DioClient(
        LocalStorageService(await SharedPreferences.getInstance()),
      );
      addTearDown(client.dispose);
      final result = await HttpOverrides.runWithHttpOverrides(
        () => HealthService(client).check(),
        _RealSockets(),
      );
      result.fold(
        (failure) => fail('Live health request failed: ${failure.runtimeType}'),
        (health) => expect(health.isHealthy, isTrue),
      );
    },
    skip: !const bool.fromEnvironment('ROEYA_LIVE_BACKEND'),
  );
}
