import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_skeleton.dart';

class DesignOptionsSkeleton extends StatelessWidget {
  const DesignOptionsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SkeletonShimmer(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < 7; index++) ...[
          SkeletonBox(width: 128 + (index % 3) * 28, height: 13),
          const SizedBox(height: StudioSpace.xxs),
          const SkeletonBox(
            height: 54,
            borderRadius: BorderRadius.all(
              Radius.circular(StudioSpace.fieldRadius),
            ),
          ),
          const SizedBox(height: StudioSpace.s),
        ],
        const SkeletonBox(width: 140, height: 18),
        const SizedBox(height: StudioSpace.xs),
        Wrap(
          spacing: StudioSpace.xs,
          runSpacing: StudioSpace.xs,
          children: [
            for (var index = 0; index < 5; index++)
              const SkeletonBox(
                width: 82,
                height: 45,
                borderRadius: BorderRadius.all(
                  Radius.circular(StudioSpace.fieldRadius),
                ),
              ),
          ],
        ),
      ],
    ),
  );
}
