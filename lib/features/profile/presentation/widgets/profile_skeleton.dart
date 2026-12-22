import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_skeleton.dart';

class ProfileSkeleton extends StatelessWidget {
  const ProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SkeletonShimmer(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SkeletonCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SkeletonAvatar(size: 50),
              const SizedBox(height: StudioSpace.m),
              const SkeletonBox(width: 180, height: 20),
              const SizedBox(height: StudioSpace.xs),
              SkeletonBox(
                width: MediaQuery.sizeOf(context).width * .58,
                height: 15,
              ),
            ],
          ),
        ),
        const SizedBox(height: StudioSpace.m),
        for (var index = 0; index < 3; index++) ...[
          const SkeletonBox(
            height: 64,
            borderRadius: BorderRadius.all(
              Radius.circular(StudioSpace.fieldRadius),
            ),
          ),
          const SizedBox(height: StudioSpace.s),
        ],
      ],
    ),
  );
}
