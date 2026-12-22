import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:roeya/core/errors/failures.dart';
import 'package:roeya/core/services/local_storage_service.dart';
import 'package:roeya/core/utils/result.dart';
import 'package:roeya/features/settings/data/repos/settings_repo.dart';

@LazySingleton(as: SettingsRepository)
class SettingsRepositoryImp implements SettingsRepository {
  const SettingsRepositoryImp(this._storage);

  final LocalStorageService _storage;

  @override
  ThemePreference get themeMode =>
      ThemePreference.values.byName(_storage.getThemeModeCode());

  @override
  String get localeCode => _storage.getLocaleCode();

  @override
  ResultVoid saveThemeMode(ThemePreference mode) =>
      _save(() => _storage.setThemeModeCode(mode.name));

  @override
  ResultVoid saveLocale(String localeCode) {
    if (!const ['en', 'ar'].contains(localeCode)) {
      return Future.value(
        const Left(Failure.validation(message: 'Unsupported locale.')),
      );
    }
    return _save(() => _storage.setLocaleCode(localeCode));
  }

  ResultVoid _save(Future<bool> Function() write) async {
    try {
      if (await write()) return const Right(unit);
    } catch (_) {
      // Preference platform exceptions stay behind the repository boundary.
    }
    return const Left(Failure.cache(message: 'Could not save preferences.'));
  }
}
