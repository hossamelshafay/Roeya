import 'package:material_ui/material_ui.dart';

/// ROEYA-ui/src/index.css palettes and shared dimensions.
import 'studio_colors.dart';

export 'studio_colors.dart';

abstract final class StudioSpace {
  static const xxs = 4.0,
      xs = 8.0,
      s = 12.0,
      m = 16.0,
      gutter = 20.0,
      l = 24.0,
      xl = 28.0,
      xxl = 32.0;
  static const fieldRadius = 16.0,
      cardRadius = 24.0,
      heroRadius = 28.0,
      pillRadius = 100.0;
  static const tapTarget = 48.0;
  static const contentWidth = 680.0;
  static const formWidth = 460.0;
}

abstract final class AppTheme {
  // One compact scale for all screens. System TextScaler remains untouched.
  static const typographyReduction = 1.0;
  static const minimumTextSize = 11.0;
  static ThemeData get light => forLocale(Brightness.light);
  static ThemeData get dark => forLocale(Brightness.dark);

  static ThemeData forLocale(Brightness brightness, {bool arabic = false}) {
    final dark = brightness == Brightness.dark;
    final colors = dark ? StudioColors.dark : StudioColors.light;
    final base = ThemeData(brightness: brightness, useMaterial3: true);
    // ThemeData's default text colors have no sizes until localized geometry
    // is merged. Resolve it before applying the shared compact size delta.
    final geometry = base.typography.geometryThemeFor(
      arabic ? ScriptCategory.tall : ScriptCategory.englishLike,
    );
    final arabicFont = 'IBMPlexSansArabic';
    final body = geometry
        .merge(base.textTheme)
        .apply(
          fontFamily: arabic ? arabicFont : 'sans-serif',
          fontSizeDelta: -typographyReduction,
          bodyColor: colors.ink,
          displayColor: colors.ink,
        );
    TextStyle heading(double size, {bool primary = true}) => TextStyle(
      fontFamily: arabic ? arabicFont : 'serif',
      fontWeight: arabic
          ? primary
                ? FontWeight.w700
                : FontWeight.w600
          : FontWeight.w400,
      letterSpacing: 0,
      height: arabic ? 1.28 : 1.12,
      color: colors.ink,
      fontSize: size - typographyReduction,
    );
    final text = body.copyWith(
      displaySmall: heading(38),
      headlineLarge: heading(34),
      headlineMedium: heading(28),
      headlineSmall: heading(24),
      titleLarge: heading(21, primary: false),
      titleMedium: arabic
          ? body.titleMedium?.copyWith(
              fontFamily: arabicFont,
              fontWeight: FontWeight.w500,
              height: 1.4,
            )
          : body.titleMedium,
      titleSmall: arabic
          ? body.titleSmall?.copyWith(
              fontFamily: arabicFont,
              fontWeight: FontWeight.w500,
              height: 1.4,
            )
          : body.titleSmall,
      bodyLarge: arabic
          ? body.bodyLarge?.copyWith(fontFamily: arabicFont, height: 1.5)
          : body.bodyLarge,
      labelSmall: body.labelSmall?.copyWith(fontSize: minimumTextSize),
      labelMedium: body.labelMedium?.copyWith(
        fontFamily: arabic ? arabicFont : null,
        fontWeight: arabic ? FontWeight.w500 : null,
        fontSize: minimumTextSize,
        height: arabic ? 1.4 : null,
      ),
      bodySmall: body.bodySmall?.copyWith(fontSize: minimumTextSize),
      bodyMedium: body.bodyMedium?.copyWith(
        height: arabic ? 1.55 : 1.45,
        letterSpacing: 0,
      ),
      labelLarge: body.labelLarge?.copyWith(
        fontFamily: arabic ? arabicFont : null,
        fontWeight: FontWeight.w600,
        letterSpacing: arabic ? 0 : .15,
        height: arabic ? 1.4 : null,
      ),
    );
    final scheme =
        ColorScheme.fromSeed(
          seedColor: colors.gold,
          brightness: brightness,
        ).copyWith(
          primary: dark ? StudioColors.champagne : StudioColors.navy,
          onPrimary: dark ? StudioColors.navy : StudioColors.ivory,
          secondary: colors.gold,
          surface: colors.surface,
          onSurface: colors.ink,
          outline: colors.muted,
          outlineVariant: colors.line,
        );
    OutlineInputBorder field(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(StudioSpace.fieldRadius),
      borderSide: BorderSide(color: color),
    );

    return base.copyWith(
      extensions: [colors],
      colorScheme: scheme,
      textTheme: text,
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StudioSpace.cardRadius),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: colors.surface,
        selectedColor: colors.sunken,
        side: BorderSide(color: colors.line),
        shape: const StadiumBorder(),
        labelStyle: text.labelLarge,
      ),
      scaffoldBackgroundColor: colors.background,
      appBarTheme: AppBarThemeData(
        backgroundColor: colors.background,
        foregroundColor: colors.ink,
        titleTextStyle: text.titleLarge,
      ),
      navigationBarTheme: NavigationBarThemeData(
        labelTextStyle: WidgetStatePropertyAll(text.labelMedium),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        labelStyle: text.bodyMedium,
        floatingLabelStyle: text.bodyMedium,
        errorStyle: text.bodySmall,
        fillColor: colors.surface,
        contentPadding: const EdgeInsets.all(StudioSpace.m),
        border: field(colors.line),
        enabledBorder: field(colors.line),
        focusedBorder: field(colors.gold),
        errorMaxLines: 3,
        errorBorder: field(scheme.error),
        focusedErrorBorder: field(scheme.error),
      ),
    );
  }
}
