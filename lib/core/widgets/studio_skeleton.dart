import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'studio_motion.dart';

part 'studio_skeleton_shapes.dart';

StudioColors _studioSkeletonColors(BuildContext context) =>
    Theme.of(context).extension<StudioColors>() ??
    (Theme.of(context).brightness == Brightness.dark
        ? StudioColors.dark
        : StudioColors.light);

class StudioSkeletonScope extends StatefulWidget {
  const StudioSkeletonScope({super.key, required this.child});

  final Widget child;

  @override
  State<StudioSkeletonScope> createState() => _StudioSkeletonScopeState();
}

class _StudioSkeletonScopeState extends State<StudioSkeletonScope>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  AppLifecycleState _lifecycle = AppLifecycleState.resumed;
  int _clients = 0;
  bool _motionAllowed = true;
  bool _tickerEnabled = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motionAllowed = StudioMotion.enabled(context);
    _tickerEnabled = TickerMode.valuesOf(context).enabled;
    _syncAnimation();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycle = state;
    _syncAnimation();
  }

  void _acquire() {
    _clients++;
    _syncAnimation();
  }

  void _release() {
    _clients = (_clients - 1).clamp(0, 1 << 30).toInt();
    _syncAnimation();
  }

  void _syncAnimation() {
    if (_clients == 0 ||
        !_motionAllowed ||
        !_tickerEnabled ||
        _lifecycle != AppLifecycleState.resumed) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  Widget build(BuildContext context) => _SkeletonScope(
    clock: _SkeletonClock(
      animation: _controller,
      acquire: _acquire,
      release: _release,
      motionAllowed: _motionAllowed,
    ),
    child: widget.child,
  );

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }
}

class _SkeletonClock {
  const _SkeletonClock({
    required this.animation,
    required this.acquire,
    required this.release,
    required this.motionAllowed,
  });

  final Animation<double> animation;
  final VoidCallback acquire;
  final VoidCallback release;
  final bool motionAllowed;
}

class _SkeletonScope extends InheritedWidget {
  const _SkeletonScope({required this.clock, required super.child});

  final _SkeletonClock clock;

  @override
  bool updateShouldNotify(_SkeletonScope oldWidget) =>
      clock.motionAllowed != oldWidget.clock.motionAllowed ||
      clock.animation != oldWidget.clock.animation;

  static _SkeletonClock? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SkeletonScope>()?.clock;
}

class SkeletonShimmer extends StatefulWidget {
  const SkeletonShimmer({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(
      Radius.circular(StudioSpace.fieldRadius),
    ),
    this.animated = true,
  });

  final Widget child;
  final BorderRadiusGeometry borderRadius;
  final bool animated;

  @override
  State<SkeletonShimmer> createState() => _SkeletonShimmerState();
}

class _SkeletonShimmerState extends State<SkeletonShimmer> {
  _SkeletonClock? _clock;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateClock();
  }

  @override
  void didUpdateWidget(covariant SkeletonShimmer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animated != widget.animated) _updateClock();
  }

  void _updateClock() {
    final next = widget.animated ? _SkeletonScope.of(context) : null;
    if (identical(next, _clock)) return;
    _clock?.release();
    _clock = next;
    _clock?.acquire();
  }

  @override
  void dispose() {
    _clock?.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = _studioSkeletonColors(context);
    final clock = _clock;
    final content = ClipRRect(
      borderRadius: widget.borderRadius,
      child: widget.child,
    );
    if (clock == null || !clock.motionAllowed || !widget.animated) {
      return ExcludeSemantics(child: content);
    }
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: clock.animation,
        child: content,
        builder: (context, child) => ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment(-1.6 + clock.animation.value * 3.2, 0),
            end: Alignment(-.6 + clock.animation.value * 3.2, 0),
            colors: [
              colors.sunken,
              Color.lerp(colors.sunken, colors.surface, .66)!,
              colors.sunken,
            ],
            stops: const [0, .5, 1],
          ).createShader(bounds),
          child: child,
        ),
      ),
    );
  }
}
