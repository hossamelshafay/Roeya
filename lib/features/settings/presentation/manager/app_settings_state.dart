part of 'app_settings_cubit.dart';

class AppSettingsState extends Equatable {
  const AppSettingsState({
    required this.themeMode,
    required this.locale,
    this.failure,
  });

  final ThemeMode themeMode;
  final Locale locale;
  final Failure? failure;

  bool get isArabic => locale.languageCode == 'ar';

  AppSettingsState copyWith({
    ThemeMode? themeMode,
    Locale? locale,
    Failure? failure,
  }) => AppSettingsState(
    themeMode: themeMode ?? this.themeMode,
    locale: locale ?? this.locale,
    failure: failure,
  );

  @override
  List<Object?> get props => [themeMode, locale, failure];
}

/// Application-wide settings ViewModel, owned by GetIt rather than a view.
