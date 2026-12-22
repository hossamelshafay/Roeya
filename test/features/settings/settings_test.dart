import 'package:dartz/dartz.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roeya/core/constants/app_constants.dart';
import 'package:roeya/core/errors/failures.dart';
import 'package:roeya/core/services/local_storage_service.dart';
import 'package:roeya/core/utils/result.dart';
import 'package:roeya/features/settings/data/repos/settings_repo.dart';
import 'package:roeya/features/settings/data/repos/settings_repo_impl.dart';
import 'package:roeya/features/settings/presentation/manager/app_settings_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<SettingsRepositoryImp> repository(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    return SettingsRepositoryImp(
      LocalStorageService(await SharedPreferences.getInstance()),
    );
  }

  test('uses system mode and English for missing or corrupt values', () async {
    final repo = await repository({
      AppConstants.themeModeKey: 'bad',
      AppConstants.localeCodeKey: 'unsupported',
    });
    expect(repo.themeMode, ThemePreference.system);
    expect(repo.localeCode, 'en');
  });

  test('restores existing preference keys', () async {
    final repo = await repository({
      AppConstants.themeModeKey: 'dark',
      AppConstants.localeCodeKey: 'ar',
    });
    final cubit = AppSettingsCubit(repo);
    expect(cubit.state.themeMode, ThemeMode.dark);
    expect(cubit.state.isArabic, isTrue);
    await cubit.close();
  });

  test('invalid stored value types fall back safely', () async {
    final repo = await repository({
      AppConstants.themeModeKey: 17,
      AppConstants.localeCodeKey: true,
    });
    expect(repo.themeMode, ThemePreference.system);
    expect(repo.localeCode, 'en');
  });

  test('persists changes and restores them in a fresh ViewModel', () async {
    final repo = await repository({});
    final cubit = AppSettingsCubit(repo);
    await cubit.setThemeMode(ThemeMode.dark);
    await cubit.setLocale(const Locale('ar', 'EG'));
    final restored = AppSettingsCubit(repo);
    expect(restored.state.locale, const Locale('ar'));
    expect(restored.state.themeMode, ThemeMode.dark);
    await cubit.close();
    await restored.close();
  });

  test(
    'rejects unsupported locales without changing active language',
    () async {
      final cubit = AppSettingsCubit(await repository({}));
      await cubit.setLocale(const Locale('fr'));
      expect(cubit.state.locale, const Locale('en'));
      expect(cubit.state.failure, isA<ValidationFailure>());
      await cubit.close();
    },
  );

  test('failed writes retain the active settings', () async {
    final cubit = AppSettingsCubit(_FailingSettingsRepository());
    await cubit.setThemeMode(ThemeMode.dark);
    await cubit.setLocale(const Locale('ar'));
    expect(cubit.state.locale, const Locale('en'));
    expect(cubit.state.themeMode, ThemeMode.system);
    expect(cubit.state.failure, isA<CacheFailure>());
    await cubit.close();
  });

  test(
    'serializes rapid selections and ignores changes after disposal',
    () async {
      final repo = await repository({});
      final cubit = AppSettingsCubit(repo);
      await Future.wait([
        cubit.setThemeMode(ThemeMode.dark),
        cubit.setThemeMode(ThemeMode.light),
      ]);
      expect(cubit.state.themeMode, ThemeMode.light);
      expect(repo.themeMode, ThemePreference.light);
      await cubit.close();
      await cubit.setLocale(const Locale('ar'));
      expect(repo.localeCode, 'en');
    },
  );
}

class _FailingSettingsRepository implements SettingsRepository {
  @override
  ThemePreference get themeMode => ThemePreference.system;
  @override
  String get localeCode => 'en';
  @override
  ResultVoid saveLocale(String localeCode) async =>
      const Left(Failure.cache(message: 'Unavailable'));
  @override
  ResultVoid saveThemeMode(ThemePreference mode) async =>
      const Left(Failure.cache(message: 'Unavailable'));
}
