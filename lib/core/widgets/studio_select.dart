import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

part 'studio_selection_panel.dart';

class StudioOption<T> {
  const StudioOption(this.value, this.label, {this.icon, this.color});
  final T value;
  final String label;
  final IconData? icon;
  final Color? color;
}

/// Keeps canonical values separate from localized labels.
class StudioSelect<T> extends StatelessWidget {
  const StudioSelect({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.icon = Icons.tune_rounded,
  });
  final String label;
  final List<StudioOption<T>> options;
  final T? value;
  final ValueChanged<T>? onChanged;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = StudioColors.of(context);
    final selected = options
        .where((option) => option.value == value)
        .firstOrNull;
    final ar = Directionality.of(context) == TextDirection.rtl;
    return Semantics(
      button: true,
      enabled: onChanged != null,
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onChanged == null
              ? null
              : () async {
                  FocusManager.instance.primaryFocus?.unfocus();
                  final result = await showModalBottomSheet<StudioOption<T>>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    showDragHandle: false,
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    barrierColor: Colors.black.withValues(alpha: .28),
                    sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
                        ? AnimationStyle.noAnimation
                        : const AnimationStyle(
                            duration: Duration(milliseconds: 320),
                            reverseDuration: Duration(milliseconds: 240),
                          ),
                    builder: (_) => _SelectionPanel<T>(
                      label: label,
                      options: options,
                      value: value,
                      icon: icon,
                    ),
                  );
                  if (result != null && context.mounted) {
                    onChanged?.call(result.value);
                  }
                },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            child: Row(
              children: [
                Icon(icon, size: 21, color: colors.muted),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: colors.muted),
                      ),
                      const SizedBox(height: 5),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 180),
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          selected?.label ?? (ar ? 'اختر' : 'Choose'),
                          style: Theme.of(context).textTheme.bodyLarge,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.unfold_more_rounded, color: colors.muted, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
