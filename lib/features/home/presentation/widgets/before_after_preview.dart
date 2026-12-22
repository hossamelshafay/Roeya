import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/studio_assets.dart';
import '../../../../core/widgets/studio_image.dart';

class BeforeAfterPreview extends StatelessWidget {
  const BeforeAfterPreview({
    super.key,
    required this.beforeLabel,
    required this.afterLabel,
  });

  final String beforeLabel, afterLabel;

  @override
  Widget build(BuildContext context) {
    final colors = StudioColors.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        Row(
          children: [
            Expanded(
              child: StudioImage.asset(
                StudioAssets.empty,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
              ),
            ),
            Expanded(
              child: StudioImage.asset(
                StudioAssets.living,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
              ),
            ),
          ],
        ),
        Align(
          alignment: Alignment.center,
          child: Container(
            width: 2,
            height: double.infinity,
            color: Colors.white.withValues(alpha: .88),
          ),
        ),
        Align(
          alignment: Alignment.center,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface.withValues(alpha: .96),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .14),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(
                Icons.compare_arrows_rounded,
                size: 22,
                color: colors.ink,
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.all(StudioSpace.xs),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: _ImageLabel(label: beforeLabel),
                  ),
                ),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: _ImageLabel(label: afterLabel),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ImageLabel extends StatelessWidget {
  const _ImageLabel({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: .56),
      borderRadius: BorderRadius.circular(StudioSpace.pillRadius),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: StudioSpace.xs,
        vertical: StudioSpace.xxs,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
    ),
  );
}
