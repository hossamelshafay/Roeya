import 'package:material_ui/material_ui.dart';

abstract final class StudioMotion {
  static const quick = Duration(milliseconds: 240);
  static const reveal = Duration(milliseconds: 440);
  static const ease = Curves.easeOutCubic;
  static bool enabled(BuildContext context) =>
      !MediaQuery.disableAnimationsOf(context) &&
      !MediaQuery.accessibleNavigationOf(context);
  static Duration duration(BuildContext context, Duration value) =>
      enabled(context) ? value : Duration.zero;
}

class StudioReveal extends StatelessWidget {
  const StudioReveal({super.key, required this.child, this.order = 0});
  final Widget child;
  final int order;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: StudioMotion.duration(
      context,
      StudioMotion.reveal + Duration(milliseconds: order * 65),
    ),
    curve: StudioMotion.ease,
    child: child,
    builder: (context, value, child) => Opacity(
      opacity: value,
      child: Transform.translate(
        offset: Offset(0, 18 * (1 - value)),
        child: child,
      ),
    ),
  );
}

class StudioScrollBehavior extends MaterialScrollBehavior {
  const StudioScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
}
