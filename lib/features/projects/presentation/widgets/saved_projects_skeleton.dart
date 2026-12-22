import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_skeleton.dart';

class SavedProjectsSkeleton extends StatelessWidget {
  const SavedProjectsSkeleton({super.key, this.count = 3});

  final int count;

  @override
  Widget build(BuildContext context) => SkeletonShimmer(
    child: SkeletonList(
      itemCount: count,
      itemBuilder: (context, index) => SkeletonCard(
        padding: const EdgeInsets.all(StudioSpace.s),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SkeletonBox(width: 190, height: 18),
            const SizedBox(height: StudioSpace.xs),
            const SkeletonBox(width: 120, height: 13),
            const SizedBox(height: StudioSpace.s),
            Wrap(
              spacing: StudioSpace.xs,
              children: [
                for (var button = 0; button < 3; button++)
                  const SkeletonBox(
                    width: 68,
                    height: 32,
                    borderRadius: BorderRadius.all(
                      Radius.circular(StudioSpace.pillRadius),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
