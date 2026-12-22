import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_controls.dart';
import '../../../../core/widgets/studio_motion.dart';

class AccountEditorSuccess extends StatelessWidget {
  const AccountEditorSuccess({
    super.key,
    required this.title,
    required this.body,
    required this.doneLabel,
    required this.onDone,
  });

  final String title, body, doneLabel;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final colors = StudioColors.of(context);
    final theme = Theme.of(context);
    final ar = Directionality.of(context) == TextDirection.rtl;
    return StudioReveal(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: StudioSpace.xl),
          StudioCard(
            child: Column(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.gold.withValues(alpha: .16),
                    shape: BoxShape.circle,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Icon(
                      Icons.check_rounded,
                      size: 40,
                      color: colors.gold,
                    ),
                  ),
                ),
                const SizedBox(height: StudioSpace.l),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: StudioSpace.s),
                Text(
                  body,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colors.muted,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: StudioSpace.xl),
                StudioButton(
                  label: doneLabel,
                  onPressed: onDone,
                  icon: ar
                      ? Icons.arrow_back_rounded
                      : Icons.arrow_forward_rounded,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AccountEditorError extends StatelessWidget {
  const AccountEditorError({
    super.key,
    required this.message,
    required this.error,
  });

  final String message;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final colors = StudioColors.of(context);
    final color = error ? Theme.of(context).colorScheme.error : colors.ink;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(StudioSpace.s),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(StudioSpace.s),
          border: Border.all(color: color.withValues(alpha: .16)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              error ? Icons.info_outline_rounded : Icons.check_circle_outline,
              color: color,
              size: 19,
            ),
            const SizedBox(width: StudioSpace.xs),
            Expanded(
              child: Text(message, style: TextStyle(color: color)),
            ),
          ],
        ),
      ),
    );
  }
}
