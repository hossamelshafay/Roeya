import 'package:roeya/features/furniture/domain/entities/visual_search_result.dart';
import 'package:roeya/features/furniture/domain/entities/furniture_product_details.dart';
import 'package:roeya/features/furniture/data/models/catalog_details_response.dart';
import 'package:roeya/features/furniture/presentation/manager/visual_search_cubit.dart';
import 'package:roeya/core/services/android_media_service.dart';
import 'package:roeya/core/utils/request_cancellation.dart';
import 'package:roeya/core/localization/app_localization_delegates.dart';

import 'dart:async';
import 'dart:convert';

import 'package:roeya/core/errors/failures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roeya/core/localization/app_localizations.dart';
import 'package:roeya/core/theme/app_theme.dart';
import 'package:roeya/core/widgets/studio_skeleton.dart';
import 'package:roeya/features/furniture/data/repos/furniture_repo.dart';
import 'package:roeya/features/furniture/presentation/widgets/furniture_skeletons.dart';
import 'package:roeya/features/furniture/presentation/views/furniture_visual_search_view.dart';

class _Repository implements FurnitureRepository {
  final requests = <(int, String?, String)>[];
  bool rejectImage = false;
  Completer<VisualSearchResult>? pending;
  @override
  Future<VisualSearchResult> visualSearch(
    Uint8List bytes,
    String mime,
    RequestCancellation token, {
    int offset = 0,
    String? selectedClass,
  }) async {
    requests.add((offset, selectedClass, mime));
    if (pending != null) return pending!.future;
    if (rejectImage) {
      throw const VisualSearchFailure(
        Failure.validation(message: 'Invalid photo'),
        issue: VisualSearchIssue.validation,
        english: 'Please choose a furniture photo.',
        arabic: 'اختر صورة أثاث.',
      );
    }
    return CatalogDetailsResponse.search({
      'predicted_class': {
        'class_id': 'sofas_armchairs',
        'name_en': 'Chairs',
        'name_ar': 'كراسي',
        'confidence': .8,
      },
      'top_predictions': [
        {
          'class_id': 'sofas_armchairs',
          'name_en': 'Chairs',
          'name_ar': 'كراسي',
          'confidence': .8,
        },
        {
          'class_id': 'beds_mattresses',
          'name_en': 'Beds',
          'name_ar': 'أسرّة',
          'confidence': .15,
        },
      ],
      'active_class': selectedClass ?? 'sofas_armchairs',
      'offset': offset,
      'has_more': offset == 0,
      'recommendations': [
        {
          'product_id': '0012345$offset',
          'name': 'Chair $offset',
          'price_egp': 100,
          'image_url': '',
          'specifications': 'Wood',
        },
      ],
    });
  }

  @override
  Future<FurnitureProductDetails> product(
    String identifier,
    RequestCancellation token,
  ) async => CatalogDetailsResponse.product({
    'product_base_name': 'Product $identifier',
    'selected_variant': {'description': 'Real detail fixture'},
  });
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const media = MethodChannel('roeya/media');
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          media,
          (call) async => call.method == 'pickImage'
              ? base64Decode(
                  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aP1sAAAAASUVORK5CYII=',
                )
              : null,
        );
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(media, null),
  );

  testWidgets(
    'visual image, paging, class override, details and clear remain functional',
    (tester) async {
      final repository = _Repository();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.forLocale(Brightness.light, arabic: false),
          localizationsDelegates: appLocalizationDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: FurnitureVisualSearchView(
            createSearch: () =>
                VisualSearchCubit(repository, const AndroidMediaService()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose a furniture image'));
      await tester.pumpAndSettle();
      final search = find.text('Analyze image and show similar');
      await tester.ensureVisible(search);
      await tester.tap(search);
      await tester.pumpAndSettle();
      expect(repository.requests.single, (0, null, 'image/png'));
      expect(find.text('Chair 0'), findsOneWidget);
      final strings = AppLocalizations.of(
        tester.element(find.byType(FurnitureVisualSearchView)),
      );
      await tester.ensureVisible(find.text(strings.loadMore));
      await tester.tap(find.text(strings.loadMore));
      await tester.pumpAndSettle();
      expect(repository.requests.last.$1, 1);
      expect(find.text('Chair 0'), findsOneWidget);
      expect(find.text('Chair 1'), findsOneWidget);
      final beds = find.widgetWithText(ChoiceChip, 'Beds (15.0%)');
      await tester.ensureVisible(beds);
      await tester.tap(beds);
      await tester.pumpAndSettle();
      expect(repository.requests.last, (0, 'beds_mattresses', 'image/png'));
      expect(find.text('Chair 1'), findsNothing);
      await tester.ensureVisible(find.text('Chair 0'));
      await tester.tap(find.text('Chair 0'));
      await tester.pumpAndSettle();
      expect(find.text('Real detail fixture'), findsOneWidget);
      expect(find.text('Add to planner'), findsNothing);
      expect(find.byIcon(Icons.add_shopping_cart_outlined), findsNothing);
      await tester.tap(find.byTooltip(strings.closeLabel));
      await tester.pumpAndSettle();
      repository.rejectImage = true;
      await tester.ensureVisible(search);
      await tester.tap(search);
      await tester.pumpAndSettle();
      expect(find.text('Please choose a furniture photo.'), findsOneWidget);
      await tester.ensureVisible(find.text(strings.removePhoto));
      await tester.tap(find.text(strings.removePhoto));
      await tester.pumpAndSettle();
      expect(find.text('Choose a furniture image'), findsOneWidget);
      expect(find.text('Chair 0'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('delayed mocked search shows and clears product skeletons', (
    tester,
  ) async {
    final repository = _Repository()..pending = Completer();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: appLocalizationDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: StudioSkeletonScope(
          child: FurnitureVisualSearchView(
            createSearch: () =>
                VisualSearchCubit(repository, const AndroidMediaService()),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Choose a furniture image'));
    await tester.pumpAndSettle();
    final search = find.text('Analyze image and show similar');
    await tester.ensureVisible(search);
    await tester.tap(search);
    await tester.pump();

    expect(find.byType(FurnitureProductsSkeleton), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);

    repository.pending!.complete(
      CatalogDetailsResponse.search({
        'predicted_class': {
          'class_id': 'seating',
          'name_en': 'Seating',
          'name_ar': 'مقاعد',
        },
        'recommendations': [],
        'has_more': false,
      }),
    );
    await tester.pumpAndSettle();
    expect(find.byType(FurnitureProductsSkeleton), findsNothing);
    expect(find.textContaining('Detected category'), findsOneWidget);
    expect(tester.takeException(), isNull);

    repository
      ..pending = null
      ..rejectImage = true;
    await tester.ensureVisible(search);
    await tester.tap(search);
    await tester.pumpAndSettle();
    expect(find.byType(FurnitureProductsSkeleton), findsNothing);
    expect(find.text('Please choose a furniture photo.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
