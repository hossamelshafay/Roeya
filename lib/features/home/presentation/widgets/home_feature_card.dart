import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_motion.dart';

class HomeFeatureCard extends StatelessWidget {
  const HomeFeatureCard({
    super.key,
    required this.title,
    required this.icon,
    required this.background,
    required this.iconColor,
    required this.order,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final Color background, iconColor;
  final int order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = StudioColors.of(context);
    return StudioReveal(
      order: order,
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(StudioSpace.cardRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: StudioSpace.xs,
              vertical: StudioSpace.m,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: SizedBox(
                    width: 62,
                    height: 62,
                    child: Icon(icon, size: 34, color: iconColor),
                  ),
                ),
                const SizedBox(height: StudioSpace.s),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
