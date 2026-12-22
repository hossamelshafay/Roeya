import 'package:injectable/injectable.dart';
import 'package:roeya/core/constants/app_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persistent key-value storage wrapper for user preferences.
@lazySingleton
class LocalStorageService {
  const LocalStorageService(this._prefs);

  final SharedPreferences _prefs;

  String getThemeModeCode() {
    final raw = _prefs.get(AppConstants.themeModeKey);
    return switch (raw) {
      'light' => 'light',
      'dark' => 'dark',
      _ => 'system',
    };
  }

  Future<bool> setThemeModeCode(String mode) {
    return _prefs.setString(AppConstants.themeModeKey, mode);
  }

  String getLocaleCode() {
    final code = _prefs.get(AppConstants.localeCodeKey);
    return code == 'ar' ? 'ar' : 'en';
  }

  Future<bool> setLocaleCode(String code) {
    if (code != 'ar' && code != 'en') {
      throw ArgumentError.value(code, 'code', 'Unsupported locale');
    }
    return _prefs.setString(AppConstants.localeCodeKey, code);
  }
}
