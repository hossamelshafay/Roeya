import 'package:roeya/features/furniture/presentation/manager/visual_search_cubit.dart';
import 'package:roeya/core/utils/request_cancellation.dart';
import 'package:dartz/dartz.dart';
import 'package:roeya/core/errors/failures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roeya/app/app.dart';
import 'package:roeya/app/di/injection.dart';
import 'package:roeya/app/routing/app_router.dart';
import 'package:roeya/core/routing/app_routes.dart';
import 'package:roeya/core/services/android_media_service.dart';
import 'package:roeya/core/services/local_storage_service.dart';
import 'package:roeya/core/theme/app_theme.dart';
import 'package:roeya/features/auth/data/repos/auth_repo.dart';
import 'package:roeya/features/auth/domain/entities/auth_account.dart';
import 'package:roeya/features/auth/presentation/manager/auth_cubit.dart';
import 'package:roeya/features/auth/presentation/manager/session_cubit.dart';
import 'package:roeya/features/auth/presentation/views/email_auth_view.dart';
import 'package:roeya/features/classification/data/repos/classification_repo.dart';
import 'package:roeya/features/classification/presentation/manager/classification_cubit.dart';
import 'package:roeya/features/classification/presentation/views/classification_view.dart';
import 'package:roeya/features/design/data/repos/design_repo.dart';
import 'package:roeya/features/design/domain/entities/design_input.dart';
import 'package:roeya/features/design/presentation/manager/design_cubit.dart';
import 'package:roeya/features/design/presentation/views/design_view.dart';
import 'package:roeya/features/furniture/data/repos/furniture_repo.dart';
import 'package:roeya/features/furniture/domain/entities/furniture_catalog.dart';
import 'package:roeya/features/furniture/presentation/manager/furniture_cubit.dart';
import 'package:roeya/features/furniture/presentation/views/furniture_view.dart';
import 'package:roeya/features/furniture/presentation/views/furniture_visual_search_view.dart';
import 'package:roeya/features/home/presentation/views/home_view.dart';
import 'package:roeya/features/home/presentation/widgets/home_feature_carousel.dart';
import 'package:roeya/features/projects/presentation/views/saved_projects_view.dart';
import 'package:roeya/features/projects/presentation/manager/projects_cubit.dart';

import 'support/empty_project_repository.dart';

import 'package:roeya/features/profile/presentation/views/profile_view.dart';
import 'package:roeya/features/settings/data/repos/settings_repo_impl.dart';
import 'package:roeya/features/settings/presentation/manager/app_settings_cubit.dart';
import 'package:roeya/features/settings/presentation/manager/server_check_cubit.dart';
import 'package:roeya/features/settings/presentation/views/settings_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Auth implements AuthRepository {
  const _Auth(this.account);
  final AuthAccount? account;
  @override
  Stream<AuthAccount?> watchAccount() => Stream.value(account);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Furniture implements FurnitureRepository {
  @override
  Future<List<FurnitureCategory>> categories(RequestCancellation token) async =>
      [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Design implements DesignRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Classification implements ClassificationRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const account = AuthAccount(
    uid: 'recovery-test',
    email: 'test@example.org',
    displayName: 'Test account',
    emailVerified: true,
  );
  late AppRouter router;
  Future<void> start(
    WidgetTester tester, {
    bool signedIn = true,
    String language = 'en',
  }) async {
    SharedPreferences.setMockInitialValues({});
    final storage = LocalStorageService(await SharedPreferences.getInstance());
    await storage.setLocaleCode(language);
    final settings = AppSettingsCubit(SettingsRepositoryImp(storage));
    final auth = _Auth(signedIn ? account : null);
    final session = SessionCubit(auth);
    sl.registerFactory<AuthCubit>(() => AuthCubit(auth));
    sl.registerFactory(
      () => ServerCheckCubit(
        ({cancellation}) async =>
            const Left(Failure.network(message: 'Offline test fixture')),
      ),
    );
    sl.registerFactory<ProjectsCubit>(
      () => ProjectsCubit(EmptyProjectRepository()),
    );
    sl.registerFactory<DesignCubit>(
      () => DesignCubit(_Design(), const AndroidMediaService()),
    );
    sl.registerSingleton<FurnitureRepository>(_Furniture());
    sl.registerFactory(
      () => VisualSearchCubit(
        sl<FurnitureRepository>(),
        const AndroidMediaService(),
      ),
    );
    sl.registerFactory<FurnitureCubit>(
      () => FurnitureCubit(sl<FurnitureRepository>()),
    );
    sl.registerFactory<ClassificationCubit>(
      () => ClassificationCubit(_Classification(), const AndroidMediaService()),
    );
    router = AppRouter(session, sl);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      router.dispose();
      final done = Future.wait([settings.close(), session.close()]);
      await tester.pump();
      await done;
      await sl.reset();
    });
    await tester.pumpWidget(RoeyaApp(settings: settings, router: router));
    await tester.pumpAndSettle();
  }

  for (final language in ['en', 'ar']) {
    testWidgets('all existing destinations remain reachable in $language', (
      tester,
    ) async {
      tester.view.physicalSize = Size(
        language == "ar" ? 320 : 768,
        language == "ar" ? 640 : 1024,
      );
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await start(tester, language: language);
      expect(find.byType(HomeView), findsOneWidget);
      expect(
        find.text(language == 'ar' ? 'مرحبًا بعودتك،' : 'Welcome back,'),
        findsOneWidget,
      );
      expect(find.text('Test account'), findsOneWidget);
      expect(find.byType(HomeFeatureCarousel), findsOneWidget);
      expect(
        find.text(
          language == 'ar' ? 'ابدأ التصميم الآن' : 'Start Designing Now',
        ),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.person_outline_rounded), findsOneWidget);
      expect(find.byIcon(Icons.settings_outlined), findsOneWidget);
      expect(find.byIcon(Icons.bookmark_outline), findsOneWidget);
      final homeHeading = find.text(
        language == 'ar'
            ? 'أي مساحة سنعيد تخيّلها اليوم؟'
            : 'What space shall we envision today?',
      );
      final header = find.byKey(const ValueKey('home-header'));
      expect(tester.getSize(header).height, 64);
      final avatar = find.byKey(const ValueKey('home-header-avatar'));
      final logo = find.byKey(const ValueKey('home-header-logo'));
      expect(tester.getSize(avatar).height, 40);
      final headingWidget = tester.widget<Text>(homeHeading);
      expect(headingWidget.maxLines, 1);
      expect(headingWidget.style?.fontSize, 15);
      final scrollableFinder = find.descendant(
        of: find.byType(HomeView),
        matching: find.byType(SingleChildScrollView),
      );
      final scrollPosition = tester
          .state<ScrollableState>(
            find.descendant(
              of: find.byType(HomeView),
              matching: find.byType(Scrollable),
            ),
          )
          .position;
      final headerPosition = tester.getTopLeft(header);
      final logoPosition = tester.getTopLeft(logo);
      final avatarPosition = tester.getTopLeft(avatar);
      final initialHeadingPosition = tester.getTopLeft(homeHeading);
      final viewport = tester.getRect(scrollableFinder);

      scrollPosition.jumpTo(scrollPosition.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(scrollPosition.pixels, greaterThan(0));
      expect(tester.getRect(header).bottom, lessThan(viewport.top));
      expect(tester.getRect(logo).bottom, lessThan(viewport.top));
      expect(tester.getRect(avatar).bottom, lessThan(viewport.top));
      expect(
        tester.getTopLeft(homeHeading).dy,
        lessThan(initialHeadingPosition.dy),
      );
      expect(find.byType(AppBar), findsNothing);

      scrollPosition.jumpTo(0);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(header), headerPosition);
      expect(tester.getTopLeft(logo), logoPosition);
      expect(tester.getTopLeft(avatar), avatarPosition);

      await tester.drag(scrollableFinder, const Offset(0, 220));
      await tester.pump();
      expect(scrollPosition.pixels, lessThan(0));
      expect(tester.getTopLeft(header).dy, greaterThan(headerPosition.dy));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(header), headerPosition);
      expect(tester.getTopLeft(logo), logoPosition);
      expect(tester.getTopLeft(avatar), avatarPosition);
      for (final (path, widget) in [
        (AppRoutes.profile, ProfileView),
        (AppRoutes.settings, SettingsView),
        (AppRoutes.savedDesigns, SavedProjectsView),
        (AppRoutes.styleClassification, ClassificationView),
        (AppRoutes.aiDesign, DesignView),
        (AppRoutes.furnitureEstimator, FurnitureView),
        (AppRoutes.furnitureVisualSearch, FurnitureVisualSearchView),
        (AppRoutes.home, HomeView),
      ]) {
        router.config.go(path);
        await tester.pumpAndSettle();
        expect(find.byType(widget), findsOneWidget, reason: path);
        expect(tester.takeException(), isNull, reason: path);
      }
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets('home feature icons use theme colors: $brightness', (
      tester,
    ) async {
      tester.binding.platformDispatcher.platformBrightnessTestValue =
          brightness;
      addTearDown(
        tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
      );
      await start(tester);

      expect(
        Theme.of(tester.element(find.byType(HomeView))).brightness,
        brightness,
      );
      final expected = [
        (
          Icons.chair_outlined,
          brightness == Brightness.dark
              ? StudioColors.dark.furnitureFeatureBackground
              : StudioColors.light.furnitureFeatureBackground,
          brightness == Brightness.dark
              ? StudioColors.dark.furnitureFeatureIcon
              : StudioColors.light.furnitureFeatureIcon,
        ),
        (
          Icons.image_search_outlined,
          brightness == Brightness.dark
              ? StudioColors.dark.visualSearchFeatureBackground
              : StudioColors.light.visualSearchFeatureBackground,
          brightness == Brightness.dark
              ? StudioColors.dark.visualSearchFeatureIcon
              : StudioColors.light.visualSearchFeatureIcon,
        ),
        (
          Icons.layers_outlined,
          brightness == Brightness.dark
              ? StudioColors.dark.classificationFeatureBackground
              : StudioColors.light.classificationFeatureBackground,
          brightness == Brightness.dark
              ? StudioColors.dark.classificationFeatureIcon
              : StudioColors.light.classificationFeatureIcon,
        ),
      ];

      for (final (iconData, background, iconColor) in expected) {
        final iconFinder = find.byWidgetPredicate(
          (widget) =>
              widget is Icon &&
              widget.icon == iconData &&
              widget.color == iconColor,
        );
        final icon = tester.widget<Icon>(iconFinder);
        final decorationFinder = find
            .ancestor(
              of: iconFinder,
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is DecoratedBox &&
                    widget.decoration is BoxDecoration &&
                    (widget.decoration as BoxDecoration).color == background,
              ),
            )
            .first;
        final decoration = tester.widget<DecoratedBox>(decorationFinder);
        expect(icon.color, iconColor);
        expect((decoration.decoration as BoxDecoration).color, background);
      }
    });
  }

  testWidgets('home feature carousel advances on its three-second interval', (
    tester,
  ) async {
    await start(tester);
    expect(find.text('Make room for a fresh idea.'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(HomeFeatureCarousel),
        matching: find.byType(AnimatedContainer),
      ),
      findsNothing,
    );
    final heading = find.text('What space shall we envision today?');
    final headingTop = tester.getTopLeft(heading).dy;
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Find the right piece for your room.'), findsOneWidget);
    expect(tester.getTopLeft(heading).dy, headingTop);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'sign in, registration and reset are reachable while signed out',
    (tester) async {
      await start(tester, signedIn: false);
      for (final (path, mode) in [
        (AppRoutes.auth, EmailAuthMode.login),
        (AppRoutes.signUp, EmailAuthMode.signUp),
        (AppRoutes.forgotPassword, EmailAuthMode.reset),
      ]) {
        router.config.go(path);
        await tester.pumpAndSettle();
        expect(
          tester.widget<EmailAuthView>(find.byType(EmailAuthView)).mode,
          mode,
        );
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'design draft and planner survive navigation between destinations',
    (tester) async {
      await start(tester);
      router.config.go(AppRoutes.aiDesign);
      await tester.pumpAndSettle();
      final designContext = tester.element(find.byType(DesignView));
      final shellDesign = BlocProvider.of<DesignCubit>(designContext);
      shellDesign.selectType(ProjectType.commercial);
      shellDesign.change(DesignField.space, 'Cafe');
      router.config.go(AppRoutes.furnitureEstimator);
      await tester.pumpAndSettle();
      final furniture = BlocProvider.of<FurnitureCubit>(
        tester.element(find.byType(FurnitureView)),
      );
      furniture.addProductToPlanner(
        const FurnitureProduct('00123456', 'Chair', '', 100, '', ''),
      );
      router.config.go(AppRoutes.home);
      await tester.pumpAndSettle();
      router.config.go(AppRoutes.aiDesign);
      await tester.pumpAndSettle();
      expect(
        BlocProvider.of<DesignCubit>(tester.element(find.byType(DesignView))),
        same(shellDesign),
      );
      expect(shellDesign.state.input.text(DesignField.space), 'Cafe');
      router.config.go(AppRoutes.furnitureEstimator);
      await tester.pumpAndSettle();
      expect(
        BlocProvider.of<FurnitureCubit>(
          tester.element(find.byType(FurnitureView)),
        ).state.catalogTotal,
        100,
      );
    },
  );
}
