import 'package:roeya/features/furniture/domain/entities/visual_search_result.dart';
import 'package:roeya/features/furniture/domain/entities/furniture_product_details.dart';
import 'package:roeya/features/furniture/data/models/catalog_details_response.dart';
import 'package:roeya/core/utils/request_cancellation.dart';
import 'package:roeya/core/localization/app_localization_delegates.dart';

import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roeya/core/localization/app_localizations.dart';
import 'package:roeya/core/theme/app_theme.dart';
import 'package:roeya/features/furniture/data/models/furniture_response.dart';
import 'package:roeya/features/furniture/data/repos/furniture_repo.dart';
import 'package:roeya/features/furniture/domain/entities/furniture_catalog.dart';
import 'package:roeya/features/furniture/domain/entities/furniture_request.dart';
import 'package:roeya/features/furniture/presentation/manager/furniture_cubit.dart';
import 'package:roeya/features/furniture/presentation/views/furniture_view.dart';

void main() {
  const response = {
    'recommendations': [
      {
        'product_id': '00123456',
        'name': 'POANG Chair',
        'category': 'Armchairs & accent chairs',
        'category_ar': 'كراسي بذراعين',
        'image_url': '/furniture/images/images-us/chair.jpg',
        'price_egp': 1234.5,
        'specifications': 'Birch veneer',
        'specifications_ar': 'قشرة بتولا',
      },
    ],
    'offset': 0,
    'has_more': false,
    'fallback_used': false,
  };

  test('parses category fields and preserves the existing product fields', () {
    final page = FurnitureResponse.page(response, 0);
    final product = page.products.single;

    expect(product.id, '00123456');
    expect(product.name, 'POANG Chair');
    expect(product.category, 'Armchairs & accent chairs');
    expect(product.categoryAr, 'كراسي بذراعين');
    expect(product.image, '/furniture/images/images-us/chair.jpg');
    expect(product.price, 1234.5);
    expect(product.specs, 'Birch veneer');
    expect(product.arabicSpecs, 'قشرة بتولا');
  });

  test(
    'planner quantities, removal and separate budget totals are preserved',
    () async {
      final repository = _FurnitureRepository();
      final cubit = FurnitureCubit(repository);
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.selectCategory(repository.category);
      await cubit.estimate();
      cubit.addEstimateToPlanner();
      final product = cubit.state.products.single;
      cubit.addProductToPlanner(product);
      cubit.addProductToPlanner(product);
      expect(cubit.state.estimatedTotal, 1234.5);
      expect(cubit.state.catalogTotal, 2469);
      cubit.changePlannerQuantity(product.id, -1);
      expect(cubit.state.catalogTotal, 1234.5);
      cubit.removePlannerItem(product.id);
      expect(cubit.state.catalogTotal, 0);
      expect(cubit.state.estimatedTotal, 1234.5);
      cubit.clearPlanner();
      expect(cubit.state.planner, isEmpty);
      expect(cubit.state.estimatedTotal, 0);
    },
  );

  for (final language in ['ar', 'en']) {
    for (final browse in [false, true]) {
      testWidgets(
        'renders localized products and details in $language; catalog=$browse',
        (tester) async {
          final repository = _FurnitureRepository();
          final cubit = FurnitureCubit(repository);
          addTearDown(cubit.close);

          await tester.pumpWidget(
            MaterialApp(
              locale: Locale(language),
              localizationsDelegates: appLocalizationDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: AppTheme.forLocale(
                Brightness.light,
                arabic: language == 'ar',
              ),
              home: BlocProvider.value(
                value: cubit,
                child: Scaffold(body: const FurnitureView()),
              ),
            ),
          );

          await cubit.load();
          await tester.pumpAndSettle();
          await cubit.selectCategory(repository.category);
          await tester.pumpAndSettle();
          if (browse) {
            await cubit.browseCatalog();
            expect(cubit.state.estimate, isNull);
            await cubit.sort(FurnitureSort.priceAsc);
            expect(cubit.state.sort, FurnitureSort.priceAsc);
          } else {
            await cubit.estimate();
          }
          await tester.pumpAndSettle();

          expect(find.text('POANG Chair'), findsOneWidget);
          expect(
            find.text(
              language == 'ar' ? 'كراسي بذراعين' : 'Armchairs & accent chairs',
            ),
            findsOneWidget,
          );
          expect(
            find.text(
              language == 'ar' ? 'Armchairs & accent chairs' : 'كراسي بذراعين',
            ),
            findsNothing,
          );

          await tester.ensureVisible(find.text('POANG Chair'));
          await tester.tap(find.text('POANG Chair'));
          await tester.pumpAndSettle();

          expect(repository.requestedProduct, '00123456');
          expect(find.text('POANG product details'), findsOneWidget);
          expect(find.text('Selected variant description'), findsOneWidget);
          await tester.tap(find.text('Large variant'));
          await tester.pumpAndSettle();
          expect(find.text('Larger chair description'), findsOneWidget);
          expect(find.byIcon(Icons.add_shopping_cart_outlined), findsNothing);
          expect(find.text('Add to planner'), findsNothing);
          expect(find.text('إضافة إلى المخطط'), findsNothing);
          expect(find.text('Add estimate to planner'), findsNothing);
          expect(find.text('إضافة التقدير إلى المخطط'), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}

class _FurnitureRepository implements FurnitureRepository {
  String? requestedProduct;
  final category = const FurnitureCategory(
    'tables_chairs',
    'Tables & chairs',
    '',
    '',
    1,
  );

  @override
  Future<List<FurnitureCategory>> categories(RequestCancellation token) async =>
      [category];

  @override
  Future<FurnitureFilters> filters(
    String category,
    String? subcategory,
    String? type,
    RequestCancellation token,
  ) async => FurnitureFilters(
    <String>{},
    <String, List<Object>>{},
    <String, Map<String, String>>{},
    false,
    null,
  );

  @override
  Future<FurnitureEstimate> predict(
    FurnitureRequest request,
    RequestCancellation token,
  ) async => const FurnitureEstimate(1234.5, 'EGP', '');

  @override
  Future<FurniturePage> recommend(
    FurnitureRequest request,
    FurnitureEstimate? estimate,
    int offset,
    FurnitureSort sort,
    RequestCancellation token,
  ) async => const FurniturePage(
    [
      FurnitureProduct(
        '00123456',
        'POANG Chair',
        '',
        1234.5,
        'Birch veneer',
        'قشرة بتولا',
        category: 'Armchairs & accent chairs',
        categoryAr: 'كراسي بذراعين',
      ),
    ],
    1,
    false,
    false,
  );

  @override
  Future<Uint8List> image(String relative) async => Uint8List(0);

  @override
  Future<FurnitureProductDetails> product(
    String identifier,
    RequestCancellation token,
  ) async {
    requestedProduct = identifier;
    return CatalogDetailsResponse.product({
      'product_base_name': 'POANG product details',
      'selected_variant': {
        'product_id': '00123456',
        'description': 'Selected variant description',
      },
      'variants': [
        {
          'product_id': '00123456',
          'variant_label': 'Standard variant',
          'description': 'Selected variant description',
          'price_egp': 1234.5,
        },
        {
          'product_id': '00123457',
          'variant_label': 'Large variant',
          'description': 'Larger chair description',
          'price_egp': 1500,
        },
      ],
    });
  }

  @override
  Future<VisualSearchResult> visualSearch(
    Uint8List bytes,
    String mime,
    RequestCancellation token, {
    int offset = 0,
    String? selectedClass,
  }) => throw UnsupportedError('Visual search is not used by these tests.');
}
