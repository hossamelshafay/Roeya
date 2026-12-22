import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_skeleton.dart';

class ProductLoadingOverlay extends StatelessWidget {
  const ProductLoadingOverlay({super.key, required this.onCancel});

  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Stack(
      children: [
        const ModalBarrier(dismissible: false, color: Colors.black54),
        Center(
          child: Material(
            color: StudioColors.of(context).surface,
            borderRadius: BorderRadius.circular(StudioSpace.cardRadius),
            child: SizedBox(
              width: 300,
              child: Padding(
                padding: const EdgeInsets.all(StudioSpace.m),
                child: SkeletonShimmer(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          const SkeletonImage(
                            width: 72,
                            height: 72,
                            borderRadius: BorderRadius.all(
                              Radius.circular(StudioSpace.xs),
                            ),
                          ),
                          const SizedBox(width: StudioSpace.s),
                          const Expanded(
                            child: SkeletonText(height: 16, lines: 2),
                          ),
                        ],
                      ),
                      const SizedBox(height: StudioSpace.m),
                      for (var index = 0; index < 3; index++) ...[
                        const SkeletonBox(height: 14),
                        const SizedBox(height: StudioSpace.xs),
                      ],
                      TextButton(
                        onPressed: onCancel,
                        child: Text(strings.cancelLabel),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
