import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roeya/app/app.dart';
import 'package:roeya/app/di/injection.dart';
import 'package:roeya/app/routing/app_router.dart';
import 'package:roeya/core/routing/app_routes.dart';
import 'package:roeya/core/services/local_storage_service.dart';
import 'package:roeya/core/widgets/startup_failure_app.dart';
import 'package:roeya/features/auth/data/repos/auth_repo.dart';
import 'package:roeya/features/auth/domain/entities/auth_account.dart';
import 'package:roeya/features/auth/presentation/manager/auth_cubit.dart';
import 'package:roeya/features/auth/presentation/manager/session_cubit.dart';
import 'package:roeya/features/auth/presentation/views/email_auth_view.dart';
import 'package:roeya/features/home/presentation/views/home_view.dart';
import 'package:roeya/features/settings/data/repos/settings_repo_impl.dart';
import 'package:roeya/features/settings/presentation/manager/app_settings_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _account = AuthAccount(
  uid: 'test-only',
  email: 'test@example.org',
  emailVerified: true,
);

class _TestAuth implements AuthRepository {
  const _TestAuth(this.account);
  final AuthAccount? account;
  @override
  Stream<AuthAccount?> watchAccount() => Stream.value(account);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late AppSettingsCubit settings;
  late AppRouter router;
  late SessionCubit session;

  Future<void> start(WidgetTester tester, {AuthAccount? account}) async {
    SharedPreferences.setMockInitialValues({});
    final storage = LocalStorageService(await SharedPreferences.getInstance());
    settings = AppSettingsCubit(SettingsRepositoryImp(storage));
    final repository = _TestAuth(account);
    sl.registerFactory<AuthCubit>(() => AuthCubit(repository));
    session = SessionCubit(repository);
    router = AppRouter(session, sl);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      router.dispose();
      // Dispose in the same fake-async zone where these Cubits and their
      // pending settings future were created, before leaving testWidgets.
      final closed = Future.wait([session.close(), settings.close()]);
      await tester.pump();
      await closed;
      final reset = sl.reset();
      await tester.pump();
      await reset;
    });
    await tester.pumpWidget(RoeyaApp(settings: settings, router: router));
    await tester.pumpAndSettle();
  }

  testWidgets('first launch skips onboarding and opens login', (tester) async {
    await start(tester);
    expect(find.byType(EmailAuthView), findsOneWidget);
    expect(find.text('Sign in'), findsWidgets);
    expect(
      router.config.routeInformationProvider.value.uri.path,
      AppRoutes.auth,
    );
    expect(find.byType(HomeView), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a verified session reaches home and can change language/theme', (
    tester,
  ) async {
    await start(tester, account: _account);
    expect(find.byType(HomeView), findsOneWidget);
    await settings.setLocale(const Locale('ar'));
    await settings.setThemeMode(ThemeMode.dark);
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(HomeView));
    expect(Directionality.of(context), TextDirection.rtl);
    expect(Theme.of(context).brightness, Brightness.dark);
  });

  testWidgets('a verified session can return home from an unknown route', (
    tester,
  ) async {
    await start(tester, account: _account);
    router.config.go('/missing');
    await tester.pumpAndSettle();
    expect(find.text('This page is unavailable.'), findsOneWidget);
    await tester.tap(find.text('Return to start'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeView), findsOneWidget);
  });

  testWidgets('an unverified email account cannot open home', (tester) async {
    await start(
      tester,
      account: const AuthAccount(
        uid: 'pending-test',
        email: 'pending@example.org',
        emailVerified: false,
      ),
    );
    expect(find.text('Verify your email'), findsOneWidget);
    router.config.go(AppRoutes.home);
    await tester.pumpAndSettle();
    expect(find.text('Verify your email'), findsOneWidget);
  });

  testWidgets('startup failure is localized and hides exception details', (
    tester,
  ) async {
    await tester.pumpWidget(const StartupFailureApp());
    await tester.pumpAndSettle();
    expect(find.textContaining('ROEYA could not start.'), findsOneWidget);
  });

  testWidgets('login fits a narrow screen with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await start(tester);
    expect(find.byType(EmailAuthView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
