import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'design_studio_options.dart';

class DesignPaletteChoices extends StatelessWidget {
  const DesignPaletteChoices({
    super.key,
    required this.palettes,
    required this.selected,
    required this.onChanged,
  });

  final List<Map> palettes;
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;

  @override
  Widget build(BuildContext context) {
    final ar = Directionality.of(context) == TextDirection.rtl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            ar ? 'لوحات الألوان' : 'Color palettes',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final palette in palettes)
              FilterChip(
                selected: listEquals(selected, palette['colors'] as List),
                label: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text((palette[ar ? 'nameAr' : 'name'] ?? '').toString()),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final hex
                              in (palette['colors'] as List).cast<String>())
                            ColoredBox(
                              color: studioSwatch(hex),
                              child: const SizedBox(width: 18, height: 14),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                onSelected: (active) => onChanged(
                  active
                      ? (palette['colors'] as List).cast<String>()
                      : const [],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
