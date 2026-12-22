import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roeya/core/constants/api_constants.dart';
import 'package:roeya/core/network/dio_client.dart';
import 'package:roeya/core/services/local_storage_service.dart';
import 'package:roeya/features/furniture/data/data_sources/furniture_data_source.dart';
import 'package:roeya/features/furniture/data/repos/furniture_repo_impl.dart';
import 'package:roeya/features/furniture/presentation/manager/furniture_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Opt in with ROEYA_LIVE_BACKEND=true and an explicit ROEYA_API_BASE_URL.
// This verifies real transport and parsing. The view has separate widget tests.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const live = bool.fromEnvironment('ROEYA_LIVE_BACKEND');

  for (final language in ['en', 'ar']) {
    test(
      'live furniture transport, fields and images in $language',
      () async {
        await HttpOverrides.runWithHttpOverrides(() async {
          SharedPreferences.setMockInitialValues({});
          final storage = LocalStorageService(
            await SharedPreferences.getInstance(),
          );
          await storage.setLocaleCode(language);
          final client = DioClient(storage);
          addTearDown(client.dispose);
          final repository = FurnitureRepositoryImp(
            FurnitureDataSource(client),
          );
          final cubit = FurnitureCubit(repository);
          addTearDown(cubit.close);
          Map<String, dynamic>? response;
          final requestLanguages = <Object?>[];
          client.client.interceptors.add(
            InterceptorsWrapper(
              onRequest: (options, handler) {
                requestLanguages.add(options.headers['Accept-Language']);
                handler.next(options);
              },
              onResponse: (result, handler) {
                if (result.requestOptions.path ==
                    ApiConstants.furnitureRecommend) {
                  response = result.data as Map<String, dynamic>;
                }
                handler.next(result);
              },
            ),
          );

          await cubit.load();
          expect(cubit.state.failure, isNull);
          expect(cubit.state.categories, hasLength(12));
          await cubit.selectCategory(
            cubit.state.categories.singleWhere((c) => c.id == 'tables_chairs'),
          );
          expect(cubit.state.failure, isNull);
          cubit.setDimension('width', '254');
          cubit.setDimension('depth', '76.2');
          cubit.setDimension('height', '76.2');
          await cubit.estimate();
          expect(cubit.state.failure, isNull);
          expect(cubit.state.estimate?.currency, 'EGP');
          expect(cubit.state.estimate?.price, greaterThan(0));
          expect(response, isNotNull);
          final rows = response!['recommendations'] as List<dynamic>;
          expect(rows, hasLength(6));
          expect(cubit.state.products, hasLength(rows.length));
          expect(cubit.state.estimate!.price, response!['predicted_price_egp']);
          cubit.setQuantity(3);
          cubit.addEstimateToPlanner();
          expect(cubit.state.planner.single.quantity, 3);
          expect(cubit.state.estimatedTotal, cubit.state.estimate!.price * 3);
          cubit.setQuantity(0);
          expect(cubit.state.quantity, 3);

          for (var index = 0; index < rows.length; index++) {
            final row = rows[index] as Map<String, dynamic>;
            final product = cubit.state.products[index];
            expect(row['product_id'], matches(RegExp(r'^\d{8}$')));
            expect(row['category'], isNotEmpty);
            expect(row['category_ar'], matches(RegExp(r'[\u0600-\u06ff]')));
            expect(product.id, row['product_id']);
            expect(product.name, row['name']);
            expect(product.category, row['category']);
            expect(product.categoryAr, row['category_ar']);
            expect(product.price, row['price_egp']);
            expect(product.specs, row['specifications']);
            expect(product.arabicSpecs, row['specifications_ar']);
            expect(product.image, row['image_url']);
            expect(
              ApiConstants.furnitureImageUrl(product.image),
              '${ApiConstants.baseUrl}${row['image_url']}',
            );
            final bytes = await repository.image(product.image);
            expect(bytes, isNotEmpty);
            final codec = await ui.instantiateImageCodec(bytes);
            final frame = await codec.getNextFrame();
            expect(frame.image.width, greaterThan(0));
            expect(frame.image.height, greaterThan(0));
            frame.image.dispose();
            codec.dispose();
          }
          expect(
            cubit.state.products.any((product) => product.id.startsWith('0')),
            isTrue,
            reason:
                'The real recommendation sample includes a leading-zero ID.',
          );
          expect(requestLanguages, everyElement(language));
        }, _LiveHttpOverrides());
      },
      skip: live
          ? false
          : 'Requires the existing live backend; opt in explicitly.',
    );
  }
}

// Use real sockets only inside the explicitly enabled live tests. No API,
// repository, parser, prediction or recommendation response is mocked.
class _LiveHttpOverrides extends HttpOverrides {}
