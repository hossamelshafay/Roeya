import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import 'before_after_preview.dart';

class AiInteriorDesignCard extends StatelessWidget {
  const AiInteriorDesignCard({
    super.key,
    required this.title,
    required this.description,
    required this.action,
    required this.beforeLabel,
    required this.afterLabel,
    required this.onTap,
  });

  final String title, description, action, beforeLabel, afterLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = StudioColors.of(context);
    final text = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(StudioSpace.heroRadius);
    final gradientStart = dark
        ? colors.surface
        : Color.lerp(colors.surface, StudioColors.beige, .34)!;
    final gradientEnd = dark
        ? colors.sunken
        : Color.lerp(colors.surface, StudioColors.ivory, .48)!;
    return LayoutBuilder(
      builder: (context, constraints) {
        final imageHeight = (constraints.maxWidth * .52).clamp(170.0, 248.0);
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [gradientStart, gradientEnd],
            ),
            borderRadius: radius,
            border: Border.all(color: colors.line),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: dark ? .18 : .07),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(StudioSpace.s),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: imageHeight,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          StudioSpace.cardRadius,
                        ),
                        child: BeforeAfterPreview(
                          beforeLabel: beforeLabel,
                          afterLabel: afterLabel,
                        ),
                      ),
                    ),
                    const SizedBox(height: StudioSpace.m),
                    Text(
                      title,
                      style: text.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: StudioSpace.xs),
                    Text(
                      description,
                      style: text.bodyMedium?.copyWith(color: colors.muted),
                    ),
                    const SizedBox(height: StudioSpace.m),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: onTap,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(
                            double.infinity,
                            StudioSpace.tapTarget + 4,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: StudioSpace.m,
                            vertical: StudioSpace.s,
                          ),
                          backgroundColor: colors.terra,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              StudioSpace.fieldRadius,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                action,
                                textAlign: TextAlign.center,
                                style: text.labelLarge?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: StudioSpace.xs),
                            Icon(
                              Directionality.of(context) == TextDirection.rtl
                                  ? Icons.arrow_back_rounded
                                  : Icons.arrow_forward_rounded,
                              size: 19,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
