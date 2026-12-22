import 'package:material_ui/material_ui.dart';

@immutable
class StudioColors extends ThemeExtension<StudioColors> {
  const StudioColors(
    this.background,
    this.surface,
    this.sunken,
    this.ink,
    this.muted,
    this.line,
    this.gold,
    this.terra,
    this.furnitureFeatureBackground,
    this.furnitureFeatureIcon,
    this.visualSearchFeatureBackground,
    this.visualSearchFeatureIcon,
    this.classificationFeatureBackground,
    this.classificationFeatureIcon,
  );

  static const navy = Color(0xFF302F2A);
  static const night = Color(0xFF0C1729);
  static const blueAccent = Color(0xFF347F9F);
  static const ivory = Color(0xFFF7F1E8);
  static const champagne = Color(0xFFD4B887);
  static const beige = Color(0xFFE8DCCB);

  static const light = StudioColors(
    Color(0xFFFAF7F2),
    Color(0xFFFFFDFA),
    Color(0xFFF0EBE2),
    navy,
    Color(0xFF696458),
    Color(0x1A12203A),
    Color(0xFFB8955A),
    Color(0xFFB5603F),
    Color(0xFFFFE9D5),
    navy,
    Color(0xFFE9EFF7),
    navy,
    Color(0xFFECE8F6),
    navy,
  );
  static const dark = StudioColors(
    Color(0xFF0B1424),
    Color(0xFF121E33),
    Color(0xFF1A2840),
    Color(0xFFF3ECE0),
    Color(0xFF98A0B0),
    Color(0x1AF3ECE0),
    champagne,
    Color(0xFFD27E5B),
    Color(0xFF3B2A22),
    Color(0xFFF0B987),
    Color(0xFF1F3341),
    Color(0xFF9CCBE8),
    Color(0xFF302A40),
    Color(0xFFC9B7EE),
  );

  static StudioColors of(BuildContext context) =>
      Theme.of(context).extension<StudioColors>()!;

  final Color background,
      surface,
      sunken,
      ink,
      muted,
      line,
      gold,
      terra,
      furnitureFeatureBackground,
      furnitureFeatureIcon,
      visualSearchFeatureBackground,
      visualSearchFeatureIcon,
      classificationFeatureBackground,
      classificationFeatureIcon;

  Color get blue => StudioColors.blueAccent;

  @override
  StudioColors copyWith({
    Color? background,
    Color? surface,
    Color? sunken,
    Color? ink,
    Color? muted,
    Color? line,
    Color? gold,
    Color? terra,
    Color? furnitureFeatureBackground,
    Color? furnitureFeatureIcon,
    Color? visualSearchFeatureBackground,
    Color? visualSearchFeatureIcon,
    Color? classificationFeatureBackground,
    Color? classificationFeatureIcon,
  }) => StudioColors(
    background ?? this.background,
    surface ?? this.surface,
    sunken ?? this.sunken,
    ink ?? this.ink,
    muted ?? this.muted,
    line ?? this.line,
    gold ?? this.gold,
    terra ?? this.terra,
    furnitureFeatureBackground ?? this.furnitureFeatureBackground,
    furnitureFeatureIcon ?? this.furnitureFeatureIcon,
    visualSearchFeatureBackground ?? this.visualSearchFeatureBackground,
    visualSearchFeatureIcon ?? this.visualSearchFeatureIcon,
    classificationFeatureBackground ?? this.classificationFeatureBackground,
    classificationFeatureIcon ?? this.classificationFeatureIcon,
  );

  @override
  StudioColors lerp(covariant StudioColors? other, double t) => other == null
      ? this
      : StudioColors(
          Color.lerp(background, other.background, t)!,
          Color.lerp(surface, other.surface, t)!,
          Color.lerp(sunken, other.sunken, t)!,
          Color.lerp(ink, other.ink, t)!,
          Color.lerp(muted, other.muted, t)!,
          Color.lerp(line, other.line, t)!,
          Color.lerp(gold, other.gold, t)!,
          Color.lerp(terra, other.terra, t)!,
          Color.lerp(
            furnitureFeatureBackground,
            other.furnitureFeatureBackground,
            t,
          )!,
          Color.lerp(furnitureFeatureIcon, other.furnitureFeatureIcon, t)!,
          Color.lerp(
            visualSearchFeatureBackground,
            other.visualSearchFeatureBackground,
            t,
          )!,
          Color.lerp(
            visualSearchFeatureIcon,
            other.visualSearchFeatureIcon,
            t,
          )!,
          Color.lerp(
            classificationFeatureBackground,
            other.classificationFeatureBackground,
            t,
          )!,
          Color.lerp(
            classificationFeatureIcon,
            other.classificationFeatureIcon,
            t,
          )!,
        );
}
