import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/studio_assets.dart';
import '../../../../core/widgets/studio_image.dart';
import '../../../../core/widgets/studio_motion.dart';

class HomeFeatureCarousel extends StatefulWidget {
  const HomeFeatureCarousel({super.key});

  @override
  State<HomeFeatureCarousel> createState() => _HomeFeatureCarouselState();
}

class _HomeFeatureCarouselState extends State<HomeFeatureCarousel> {
  static const _interval = Duration(seconds: 3);
  static const _transition = Duration(milliseconds: 520);

  Timer? _timer;
  int _currentPage = 0;
  late List<_CarouselSlide> _slides;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _slides = _localizedSlides(AppLocalizations.of(context));
    _syncTimer();
  }

  void _syncTimer() {
    _timer?.cancel();
    if (!StudioMotion.enabled(context) ||
        !TickerMode.valuesOf(context).enabled) {
      return;
    }
    _timer = Timer.periodic(_interval, (_) {
      if (!mounted || !TickerMode.valuesOf(context).enabled) return;
      setState(() => _currentPage = (_currentPage + 1) % _slides.length);
    });
  }

  Widget _transitionBuilder(Widget child, Animation<double> animation) {
    final direction = Directionality.of(context);
    final offset = Tween<Offset>(
      begin: Offset(direction == TextDirection.rtl ? -.025 : .025, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: animation, curve: StudioMotion.ease));
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(position: offset, child: child),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final direction = Directionality.of(context);
    final slide = _slides[_currentPage];
    return LayoutBuilder(
      builder: (context, bounds) {
        final compact =
            bounds.maxWidth < 380 ||
            MediaQuery.textScalerOf(context).scale(14) > 18;
        final heroHeight = compact ? 315.0 : 325.0;
        final copyWidth = bounds.maxWidth * (compact ? .72 : .66);
        final copyHeight = compact ? 148.0 : 154.0;

        return SizedBox(
          height: heroHeight,
          child: Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              PositionedDirectional(
                end: -StudioSpace.gutter,
                top: 0,
                bottom: StudioSpace.m,
                width: bounds.maxWidth * .82,
                child: AnimatedSwitcher(
                  duration: StudioMotion.duration(context, _transition),
                  switchInCurve: StudioMotion.ease,
                  switchOutCurve: Curves.easeInCubic,
                  layoutBuilder: (currentChild, previousChildren) => Stack(
                    fit: StackFit.expand,
                    children: [...previousChildren, ?currentChild],
                  ),
                  transitionBuilder: _transitionBuilder,
                  child: _HeroImage(
                    key: ValueKey('hero-image-$_currentPage'),
                    asset: slide.asset,
                    direction: direction,
                    background: Theme.of(context).scaffoldBackgroundColor,
                  ),
                ),
              ),
              PositionedDirectional(
                start: 0,
                top: 0,
                bottom: StudioSpace.m,
                width: copyWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      height: copyHeight,
                      width: double.infinity,
                      child: AnimatedSwitcher(
                        duration: StudioMotion.duration(context, _transition),
                        switchInCurve: StudioMotion.ease,
                        switchOutCurve: Curves.easeInCubic,
                        layoutBuilder: (currentChild, previousChildren) =>
                            Stack(
                              alignment: AlignmentDirectional.topStart,
                              children: [...previousChildren, ?currentChild],
                            ),
                        transitionBuilder: _transitionBuilder,
                        child: _FeatureCopy(
                          key: ValueKey('hero-copy-$_currentPage'),
                          slide: slide,
                          label: strings.homeExploreLabel,
                          compact: compact,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static List<_CarouselSlide> _localizedSlides(AppLocalizations strings) => [
    _CarouselSlide(
      title: strings.homeHeroDesignTitle,
      description: strings.homeHeroDesignBody,
      asset: StudioAssets.living,
    ),
    _CarouselSlide(
      title: strings.homeHeroFurnitureTitle,
      description: strings.homeHeroFurnitureBody,
      asset: StudioAssets.chair,
    ),
    _CarouselSlide(
      title: strings.homeHeroStyleTitle,
      description: strings.homeHeroStyleBody,
      asset: StudioAssets.japandi,
    ),
  ];
}

class _HeroImage extends StatelessWidget {
  const _HeroImage({
    super.key,
    required this.asset,
    required this.direction,
    required this.background,
  });

  final String asset;
  final TextDirection direction;
  final Color background;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      StudioImage.asset(
        asset,
        fit: BoxFit.cover,
        alignment: direction == TextDirection.rtl
            ? Alignment.centerLeft
            : Alignment.centerRight,
        excludeFromSemantics: true,
      ),
      Positioned.fill(
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional.centerStart,
                end: AlignmentDirectional.centerEnd,
                colors: [
                  background,
                  background.withValues(alpha: .96),
                  background.withValues(alpha: .58),
                  background.withValues(alpha: 0),
                ],
                stops: const [0, .27, .48, .68],
              ),
            ),
          ),
        ),
      ),
      Positioned.fill(
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  background,
                  background.withValues(alpha: 0),
                  background.withValues(alpha: 0),
                  background,
                ],
                stops: const [0, .15, .84, 1],
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class _FeatureCopy extends StatelessWidget {
  const _FeatureCopy({
    super.key,
    required this.slide,
    required this.label,
    required this.compact,
  });

  final _CarouselSlide slide;
  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = StudioColors.of(context);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.labelSmall?.copyWith(
            color: colors.blue,
            fontWeight: FontWeight.w700,
            letterSpacing: .2,
          ),
        ),
        const SizedBox(height: StudioSpace.xxs),
        Text(
          slide.title,
          maxLines: compact ? 2 : 2,
          overflow: TextOverflow.ellipsis,
          style: text.titleLarge?.copyWith(
            fontSize: compact ? 19 : 21,
            fontWeight: FontWeight.w700,
            height: 1.15,
          ),
        ),
        const SizedBox(height: StudioSpace.xxs),
        Text(
          slide.description,
          maxLines: compact ? 3 : 2,
          overflow: TextOverflow.ellipsis,
          style: text.bodySmall?.copyWith(color: colors.muted, height: 1.4),
        ),
      ],
    );
  }
}

class _CarouselSlide {
  const _CarouselSlide({
    required this.title,
    required this.description,
    required this.asset,
  });

  final String title, description, asset;
}
