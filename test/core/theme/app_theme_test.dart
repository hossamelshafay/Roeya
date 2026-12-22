import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roeya/core/theme/app_theme.dart';

void main() {
  test(
    'home feature colors preserve light identity and contrast in dark mode',
    () {
      final light = StudioColors.light;
      final dark = StudioColors.dark;
      expect(light.furnitureFeatureBackground, const Color(0xFFFFE9D5));
      expect(light.visualSearchFeatureBackground, const Color(0xFFE9EFF7));
      expect(light.classificationFeatureBackground, const Color(0xFFECE8F6));
      for (final (background, foreground) in [
        (dark.furnitureFeatureBackground, dark.furnitureFeatureIcon),
        (dark.visualSearchFeatureBackground, dark.visualSearchFeatureIcon),
        (dark.classificationFeatureBackground, dark.classificationFeatureIcon),
      ]) {
        expect(background.computeLuminance(), lessThan(.12));
        expect(foreground.computeLuminance(), greaterThan(.45));
      }
    },
  );

  for (final arabic in [false, true]) {
    for (final brightness in Brightness.values) {
      test('compact typography resolves geometry: ar=$arabic $brightness', () {
        final base = ThemeData(brightness: brightness, useMaterial3: true);
        final geometry = base.typography.geometryThemeFor(
          arabic ? ScriptCategory.tall : ScriptCategory.englishLike,
        );
        final theme = AppTheme.forLocale(brightness, arabic: arabic);
        expect(
          theme.textTheme.bodyLarge!.fontSize,
          geometry.bodyLarge!.fontSize! - AppTheme.typographyReduction,
        );
        expect(
          theme.textTheme.bodyMedium!.fontSize,
          geometry.bodyMedium!.fontSize! - AppTheme.typographyReduction,
        );
        expect(theme.textTheme.headlineLarge!.fontSize, 33);
        expect(theme.textTheme.bodySmall!.fontSize, AppTheme.minimumTextSize);
        expect(theme.textTheme.labelSmall!.fontSize, AppTheme.minimumTextSize);
        expect(theme.textTheme.labelMedium!.fontSize, AppTheme.minimumTextSize);
        expect(
          theme.textTheme.bodyMedium!.fontFamily,
          arabic ? 'IBMPlexSansArabic' : 'sans-serif',
        );
        if (arabic) {
          expect(theme.textTheme.bodyMedium!.fontWeight, FontWeight.w400);
          expect(theme.textTheme.labelMedium!.fontWeight, FontWeight.w500);
          expect(theme.textTheme.titleLarge!.fontWeight, FontWeight.w600);
          expect(theme.textTheme.headlineLarge!.fontWeight, FontWeight.w700);
        }
        expect(
          theme.textTheme.bodyMedium!.color,
          (brightness == Brightness.dark
                  ? StudioColors.dark
                  : StudioColors.light)
              .ink,
        );
      });
    }
  }
}
