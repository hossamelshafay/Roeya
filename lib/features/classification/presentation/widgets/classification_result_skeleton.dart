import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_skeleton.dart';

class ClassificationResultSkeleton extends StatelessWidget {
  const ClassificationResultSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SkeletonShimmer(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SkeletonBox(width: 190, height: 23),
        const SizedBox(height: StudioSpace.xs),
        const SkeletonBox(height: 15),
        const SizedBox(height: StudioSpace.xxs),
        const SkeletonBox(width: 230, height: 15),
        const SizedBox(height: StudioSpace.m),
        for (var index = 0; index < 3; index++) ...[
          const SkeletonBox(
            height: 48,
            borderRadius: BorderRadius.all(
              Radius.circular(StudioSpace.fieldRadius),
            ),
          ),
          const SizedBox(height: StudioSpace.xs),
        ],
      ],
    ),
  );
}
