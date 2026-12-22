import 'package:material_ui/material_ui.dart';

import '../constants/app_constants.dart';
import '../theme/app_theme.dart';
import 'studio_motion.dart';

class StudioLogo extends StatelessWidget {
  const StudioLogo({super.key, this.width = 54, this.fit = BoxFit.contain});
  final double width;
  final BoxFit fit;
  @override
  Widget build(BuildContext context) => Image.asset(
    AppConstants.logoAsset,
    width: width,
    fit: fit,
    excludeFromSemantics: true,
  );
}

class StudioButton extends StatelessWidget {
  const StudioButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.outlined = false,
    this.gold = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy, outlined, gold;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (busy)
          const Padding(
            padding: EdgeInsetsDirectional.only(end: StudioSpace.xs),
            child: SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        Flexible(child: Text(label, textAlign: TextAlign.center)),
        if (!busy && icon != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: StudioSpace.xs),
            child: Icon(icon, size: 18),
          ),
      ],
    );
    final callback = busy ? null : onPressed;
    const minimum = Size(0, StudioSpace.tapTarget);
    return outlined
        ? OutlinedButton(
            onPressed: callback,
            style: OutlinedButton.styleFrom(minimumSize: minimum),
            child: child,
          )
        : FilledButton(
            onPressed: callback,
            style: FilledButton.styleFrom(
              minimumSize: minimum,
              backgroundColor: gold ? StudioColors.champagne : null,
              foregroundColor: gold ? StudioColors.navy : null,
            ),
            child: child,
          );
  }
}

class StudioField extends StatefulWidget {
  const StudioField({
    super.key,
    required this.controller,
    required this.label,
    this.validator,
    this.keyboard,
    this.autofill,
    this.secret = false,
    this.ltr = false,
    this.enabled = true,
    this.visibilityLabel,
    this.onSubmitted,
    this.leadingIcon,
    this.autovalidateMode,
  });
  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;
  final TextInputType? keyboard;
  final Iterable<String>? autofill;
  final bool secret, ltr, enabled;
  final String? visibilityLabel;
  final IconData? leadingIcon;
  final AutovalidateMode? autovalidateMode;
  final ValueChanged<String>? onSubmitted;

  @override
  State<StudioField> createState() => _StudioFieldState();
}

class _StudioFieldState extends State<StudioField> {
  bool _revealed = false;

  @override
  Widget build(BuildContext context) => TextFormField(
    style: Theme.of(context).textTheme.bodyLarge,
    controller: widget.controller,
    validator: widget.validator,
    autovalidateMode: widget.autovalidateMode,
    keyboardType: widget.keyboard,
    autofillHints: widget.autofill,
    textDirection: widget.ltr ? TextDirection.ltr : null,
    enabled: widget.enabled,
    obscureText: widget.secret && !_revealed,
    autocorrect: !widget.secret && !widget.ltr,
    enableSuggestions: !widget.secret && !widget.ltr,
    onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
    textInputAction: widget.onSubmitted == null
        ? TextInputAction.next
        : TextInputAction.done,
    onFieldSubmitted: widget.onSubmitted,
    decoration: InputDecoration(
      labelText: widget.label,
      prefixIcon: widget.leadingIcon == null
          ? null
          : Icon(widget.leadingIcon, size: 19),
      suffixIcon: widget.secret
          ? IconButton(
              tooltip: widget.visibilityLabel,
              onPressed: widget.enabled
                  ? () => setState(() => _revealed = !_revealed)
                  : null,
              icon: Icon(
                _revealed
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
            )
          : null,
    ),
  );
}

class StudioCard extends StatelessWidget {
  const StudioCard({
    super.key,
    required this.child,
    this.onTap,
    this.selected = false,
  });
  final Widget child;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = StudioColors.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(StudioSpace.cardRadius),
      side: BorderSide(color: selected ? colors.gold : colors.line),
    );
    return AnimatedContainer(
      duration: StudioMotion.duration(context, StudioMotion.quick),
      curve: StudioMotion.ease,
      decoration: ShapeDecoration(
        color: selected ? colors.sunken : colors.surface,
        shape: shape,
      ),
      child: Material(
        color: Colors.transparent,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(StudioSpace.m),
            child: child,
          ),
        ),
      ),
    );
  }
}

class StudioChoice extends StatelessWidget {
  const StudioChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
  });
  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    label: Text(label),
    selected: selected,
    onSelected: onSelected,
    selectedColor: StudioColors.of(context).sunken,
  );
}

class StudioContent extends StatelessWidget {
  const StudioContent({
    super.key,
    required this.child,
    this.maxWidth = StudioSpace.contentWidth,
  });
  final Widget child;
  final double maxWidth;
  @override
  Widget build(BuildContext context) => StudioReveal(
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: const EdgeInsets.all(StudioSpace.gutter),
          child: child,
        ),
      ),
    ),
  );
}
