/// Application-wide constants for ROEYA.
abstract final class AppConstants {
  static const String appName = 'ROEYA';
  static const String appNameAr = 'رؤية';
  static const String appVersion = '1.0.0';
  static const String defaultCurrency = 'EGP';

  // Local storage keys
  static const String themeModeKey = 'roeya_theme_mode';
  static const String localeCodeKey = 'roeya_locale_code';

  // Image generation dimension constraints (Cloudflare FLUX.2)
  static const int minImageDim = 256;
  static const int maxImageDim = 2048;
  static const int defaultImageDim = 1024;
  static const int imageDimStep = 8;

  // Assets
  static const String logoAsset = 'assets/logo.png';
}
