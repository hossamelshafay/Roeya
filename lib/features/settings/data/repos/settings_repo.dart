import 'package:roeya/core/utils/result.dart';

enum ThemePreference { system, light, dark }

abstract interface class SettingsRepository {
  ThemePreference get themeMode;
  String get localeCode;
  ResultVoid saveThemeMode(ThemePreference mode);
  ResultVoid saveLocale(String localeCode);
}
