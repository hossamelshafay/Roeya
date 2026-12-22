import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'studio_image.dart';

class StudioPhotoPicker extends StatelessWidget {
  const StudioPhotoPicker({
    super.key,
    required this.asset,
    required this.label,
    required this.onTap,
  });
  final String asset, label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    child: Material(
      borderRadius: BorderRadius.circular(StudioSpace.cardRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 158,
              child: StudioImage.asset(asset, fit: BoxFit.cover),
            ),
            Padding(
              padding: const EdgeInsets.all(StudioSpace.m),
              child: Row(
                children: [
                  const Icon(Icons.add_photo_alternate_outlined),
                  const SizedBox(width: StudioSpace.s),
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
