import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_skeleton.dart';

class FurnitureCatalogSkeleton extends StatelessWidget {
  const FurnitureCatalogSkeleton({super.key, this.count = 4});

  final int count;

  @override
  Widget build(BuildContext context) => SkeletonShimmer(
    child: SkeletonList(
      itemCount: count,
      itemBuilder: (context, index) => SkeletonCard(
        padding: const EdgeInsets.all(StudioSpace.s),
        child: Row(
          children: [
            const SkeletonBox(
              width: 54,
              height: 54,
              borderRadius: BorderRadius.all(Radius.circular(StudioSpace.xs)),
            ),
            const SizedBox(width: StudioSpace.s),
            const Expanded(child: SkeletonText(height: 17)),
            const SizedBox(width: StudioSpace.s),
            SkeletonBox(width: 28, height: 13),
          ],
        ),
      ),
    ),
  );
}

class FurnitureFiltersSkeleton extends StatelessWidget {
  const FurnitureFiltersSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SkeletonShimmer(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < 5; index++) ...[
          const SkeletonBox(width: 110, height: 13),
          const SizedBox(height: StudioSpace.xxs),
          const SkeletonBox(
            height: 54,
            borderRadius: BorderRadius.all(
              Radius.circular(StudioSpace.fieldRadius),
            ),
          ),
          const SizedBox(height: StudioSpace.s),
        ],
        Wrap(
          spacing: StudioSpace.xs,
          runSpacing: StudioSpace.xs,
          children: [
            for (var index = 0; index < 4; index++)
              const SkeletonBox(
                width: 82,
                height: 34,
                borderRadius: BorderRadius.all(
                  Radius.circular(StudioSpace.pillRadius),
                ),
              ),
          ],
        ),
      ],
    ),
  );
}

class FurnitureProductsSkeleton extends StatelessWidget {
  const FurnitureProductsSkeleton({super.key, this.count = 3});

  final int count;

  @override
  Widget build(BuildContext context) => SkeletonShimmer(
    child: SkeletonList(
      itemCount: count,
      itemBuilder: (context, index) => SkeletonCard(
        padding: const EdgeInsets.all(StudioSpace.s),
        child: Row(
          children: [
            const SkeletonImage(
              width: 80,
              height: 80,
              borderRadius: BorderRadius.all(Radius.circular(StudioSpace.xs)),
            ),
            const SizedBox(width: StudioSpace.s),
            const Expanded(
              child: SkeletonText(height: 14, lines: 3, spacing: 7),
            ),
          ],
        ),
      ),
    ),
  );
}
