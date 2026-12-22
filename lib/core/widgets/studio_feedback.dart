import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'studio_motion.dart';
import 'studio_skeleton.dart';

export 'studio_skeleton.dart';

enum StudioStatus { empty, error, success, loading }

class StudioStateBlock extends StatelessWidget {
  const StudioStateBlock({
    super.key,
    required this.status,
    required this.title,
    this.body,
    this.action,
  });
  final StudioStatus status;
  final String title;
  final String? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<StudioColors>() ?? StudioColors.light;
    final icon = switch (status) {
      StudioStatus.empty => Icons.architecture_outlined,
      StudioStatus.error => Icons.info_outline,
      StudioStatus.success => Icons.check_circle_outline,
      StudioStatus.loading => Icons.hourglass_empty,
    };
    return Semantics(
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (status == StudioStatus.loading)
            const StudioSkeleton()
          else
            Icon(
              icon,
              color: status == StudioStatus.error ? colors.terra : colors.gold,
              size: 32,
            ),
          const SizedBox(height: StudioSpace.s),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          if (body != null) ...[
            const SizedBox(height: StudioSpace.xxs),
            Text(body!, textAlign: TextAlign.center),
          ],
          if (action != null) ...[
            const SizedBox(height: StudioSpace.m),
            action!,
          ],
        ],
      ),
    );
  }
}

Future<T?> showStudioSheet<T>(
  BuildContext context, {
  required String title,
  required Widget child,
}) => showModalBottomSheet<T>(
  context: context,
  sheetAnimationStyle: StudioMotion.enabled(context)
      ? const AnimationStyle(
          duration: StudioMotion.reveal,
          reverseDuration: StudioMotion.quick,
        )
      : AnimationStyle.noAnimation,
  useSafeArea: true,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: StudioSpace.s),
          child,
        ],
      ),
    ),
  ),
);

Future<bool> showStudioConfirmation(
  BuildContext context, {
  required String title,
  required String body,
  required String cancel,
  required String confirm,
}) async =>
    await showDialog<bool>(
      context: context,
      animationStyle: StudioMotion.enabled(context)
          ? const AnimationStyle(
              duration: StudioMotion.quick,
              reverseDuration: StudioMotion.quick,
            )
          : AnimationStyle.noAnimation,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirm),
          ),
        ],
      ),
    ) ??
    false;
