import 'package:roeya/core/localization/app_localization_delegates.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:roeya/core/localization/app_localizations.dart';
import 'package:roeya/core/network/dio_client.dart';
import 'package:roeya/core/services/local_storage_service.dart';
import 'package:roeya/core/theme/app_theme.dart';
import 'package:roeya/core/widgets/studio_controls.dart';
import 'package:roeya/features/furniture/data/data_sources/furniture_data_source.dart';
import 'package:roeya/features/furniture/data/repos/furniture_repo_impl.dart';
import 'package:roeya/features/furniture/presentation/manager/furniture_cubit.dart';
import 'package:roeya/features/furniture/presentation/views/furniture_view.dart';
import 'package:roeya/features/furniture/presentation/widgets/product_image.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Explicit live backend prerequisite, shared with furniture_live_data_test.dart.
void main() {
  const live = bool.fromEnvironment('ROEYA_LIVE_BACKEND');
  for (final language in ['en', 'ar']) {
    testWidgets('renders live recommendation categories and images in $language', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(600, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      // Widget tests default to Ahem boxes. Load real Windows fonts for
      // readable English and shaped Arabic screenshot evidence.
      await tester.runAsync(() async {
        for (final font in {'sans-serif': 'arial', 'serif': 'times'}.entries) {
          final loader = FontLoader(font.key);
          loader.addFont(
            File('C:/Windows/Fonts/${font.value}.ttf')
                .readAsBytes()
                .then((bytes) => ByteData.sublistView(bytes)),
          );
          await loader.load();
        }
      });
      SharedPreferences.setMockInitialValues({});
      final storage = LocalStorageService(
        await SharedPreferences.getInstance(),
      );
      await storage.setLocaleCode(language);
      final client = DioClient(storage);
      addTearDown(client.dispose);
      // Real sockets; the production client, repository, Cubit and view remain
      // unchanged. No API response or model inference is substituted.
      final repository = FurnitureRepositoryImp(FurnitureDataSource(client));
      final cubit = FurnitureCubit(repository);
      addTearDown(() => tester.runAsync(cubit.close));
      const captureKey = ValueKey('live-furniture-capture');
      await tester.pumpWidget(
        RepaintBoundary(
          key: captureKey,
          child: MaterialApp(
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
        ),
      );
      await tester.runAsync(() async {
        await HttpOverrides.runWithHttpOverrides(
          cubit.load,
          _LiveHttpOverrides(),
        );
      });
      expect(cubit.state.failure, isNull);
      await tester.pumpAndSettle();
      final category = cubit.state.categories.singleWhere(
        (item) => item.id == 'tables_chairs',
      );
      final categoryName = language == 'ar' ? category.arabic : category.name;
      await tester.ensureVisible(find.text(categoryName));
      await tester.runAsync(() async {
        await HttpOverrides.runWithHttpOverrides(() async {
          final done = cubit.stream.firstWhere(
            (state) => !state.busy && state.filters != null,
          );
          await tester.tap(find.text(categoryName));
          await done.timeout(const Duration(seconds: 30));
        }, _LiveHttpOverrides());
      });
      await tester.pumpAndSettle();
      final strings = AppLocalizations.of(
        tester.element(find.byType(FurnitureView)),
      );
      // Enter cm via the actual form, then request a real estimate using the
      // visible button. It triggers prediction and recommendations normally.
      for (final entry in {
        'width': '254',
        'depth': '76.2',
        'height': '76.2',
      }.entries) {
        final field = find.byKey(
          ValueKey<(String?, String)>((category.id, entry.key)),
        );
        await tester.ensureVisible(field);
        await tester.enterText(field, entry.value);
      }
      await tester.ensureVisible(find.text(strings.estimatePrice));
      await tester.runAsync(() async {
        await HttpOverrides.runWithHttpOverrides(() async {
          final done = cubit.stream.firstWhere(
            (state) => !state.busy && state.products.isNotEmpty,
          );
          await tester.tap(find.text(strings.estimatePrice));
          await done.timeout(const Duration(seconds: 60));
          await Future.wait(
            cubit.state.products.map(
              (product) => repository.image(product.image),
            ),
          );
        }, _LiveHttpOverrides());
      });
      expect(cubit.state.failure, isNull);
      expect(cubit.state.products, hasLength(6));
      // Subscribe image widgets before yielding to the real event loop. Settling
      // here would wait forever on loading animations while sockets are paused.
      await tester.pump();
      // FutureBuilder listeners also need the real event loop to deliver
      // completed socket futures after widgets subscribe during a pump.
      await tester.runAsync(() async {
        await Future.wait(
          cubit.state.products.map((product) async {
            final bytes = await repository.image(product.image);
            await precacheImage(
              ResizeImage.resizeIfNeeded(240, null, MemoryImage(bytes)),
              tester.element(find.byType(FurnitureView)),
            );
          }),
        );
      });
      await tester.pumpAndSettle();
      final direction = language == 'ar'
          ? TextDirection.rtl
          : TextDirection.ltr;
      final prices = NumberFormat.currency(locale: language, name: 'EGP');
      for (final product in cubit.state.products) {
        final card = find.ancestor(
          of: find.byKey(ValueKey(product.id)),
          matching: find.byType(StudioCard),
        );
        expect(card, findsOneWidget);
        final categoryLabel = language == 'ar'
            ? product.categoryAr
            : product.category;
        final otherLabel = language == 'ar'
            ? product.category
            : product.categoryAr;
        final text = find.descendant(
          of: card,
          matching: find.text(categoryLabel),
        );
        expect(text, findsOneWidget);
        expect(
          find.descendant(of: card, matching: find.text(otherLabel)),
          findsNothing,
        );
        expect(
          find.descendant(of: card, matching: find.text(product.name)),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: card,
            matching: find.text(prices.format(product.price)),
          ),
          findsOneWidget,
        );
        expect(Directionality.of(tester.element(text)), direction);
        await tester.ensureVisible(card);
        await tester.pumpAndSettle();
        final paragraph = tester.renderObject<RenderParagraph>(text);
        expect(paragraph.text.toPlainText(), categoryLabel);
        expect(paragraph.textDirection, direction);
        expect(
          tester.getRect(text).overlaps(const Rect.fromLTWH(0, 0, 600, 900)),
          isTrue,
        );
        final image = find.descendant(of: card, matching: find.byType(Image));
        expect(image, findsOneWidget);
        expect(
          tester.widget<ProductImage>(find.byKey(ValueKey(product.id))).path,
          product.image,
        );
      }
      final first = cubit.state.products.first;
      await tester.ensureVisible(
        find.ancestor(
          of: find.byKey(ValueKey(first.id)),
          matching: find.byType(StudioCard),
        ),
      );
      await tester.pumpAndSettle();
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(captureKey),
      );
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File(
          'reports/furniture_category_verification/fixes/rendered_$language.png',
        );
        await file.parent.create(recursive: true);
        await file.writeAsBytes(png!.buffer.asUint8List());
        image.dispose();
      });
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }, skip: !live);
  }
}

class _LiveHttpOverrides extends HttpOverrides {}
