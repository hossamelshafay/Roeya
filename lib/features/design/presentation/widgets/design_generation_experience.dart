import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_motion.dart';
import '../../domain/entities/design_input.dart';
import 'design_blueprint_painter.dart';
import 'design_studio_options.dart';

class DesignGenerationExperience extends StatefulWidget {
  const DesignGenerationExperience({super.key, required this.input});

  final DesignInput input;

  @override
  State<DesignGenerationExperience> createState() =>
      _DesignGenerationExperienceState();
}

class _DesignGenerationExperienceState extends State<DesignGenerationExperience>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _animation;
  AppLifecycleState _lifecycle = AppLifecycleState.resumed;
  bool _motionAllowed = true;
  bool _tickerEnabled = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _animation = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motionAllowed = StudioMotion.enabled(context);
    _tickerEnabled = TickerMode.valuesOf(context).enabled;
    _syncAnimation();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycle = state;
    _syncAnimation();
  }

  void _syncAnimation() {
    if (!_motionAllowed ||
        !_tickerEnabled ||
        _lifecycle != AppLifecycleState.resumed) {
      _animation.stop();
    } else if (!_animation.isAnimating) {
      _animation.repeat();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = StudioColors.of(context);
    final photo = widget.input.images[DesignImageRole.space];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RepaintBoundary(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(StudioSpace.heroRadius),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: photo == null
                  ? CustomPaint(
                      painter: DesignBlueprintPainter(
                        _animation,
                        colors,
                        animated: _motionAllowed,
                      ),
                    )
                  : Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.memory(
                          photo.bytes,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => ColoredBox(
                            color: colors.sunken,
                            child: Center(
                              child: Icon(
                                Icons.broken_image_outlined,
                                color: colors.muted,
                                semanticLabel: strings.renderFailed,
                              ),
                            ),
                          ),
                        ),
                        CustomPaint(
                          painter: _ScanPainter(
                            _animation,
                            colors,
                            animated: _motionAllowed,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
        const SizedBox(height: StudioSpace.s),
        Text(
          strings.generatingDesign,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: StudioSpace.xxs),
        Text(strings.generatingDesignBody),
        if (photo == null) ...[
          const SizedBox(height: StudioSpace.s),
          _Preferences(input: widget.input),
        ],
      ],
    );
  }
}

class _Preferences extends StatelessWidget {
  const _Preferences({required this.input});

  final DesignInput input;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final selectedColors = {
      ...input.palette,
      ...(input.text(DesignField.colors) ?? '')
          .split(RegExp('[,،]'))
          .map((color) => color.trim())
          .where((color) => color.isNotEmpty),
    };
    final entries = <(String, String)>[
      if (input.type case final type?)
        (strings.projectTypeLabel, projectLabel(strings, type)),
      if (input.text(DesignField.space) case final room?)
        (strings.roomType, room),
      if (input.style != null)
        (
          strings.designStyle,
          input.style == 'Other'
              ? input.text(DesignField.customStyle) ?? strings.customStyleLabel
              : designStyleLabel(strings, input.style),
        ),
      if (input.text(DesignField.mood) case final mood?)
        (strings.moodLabel, mood),
    ];
    if (entries.isEmpty && selectedColors.isEmpty) {
      return const SizedBox.shrink();
    }

    final colors = StudioColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.sunken.withValues(alpha: .72),
        borderRadius: BorderRadius.circular(StudioSpace.fieldRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(StudioSpace.s),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (label, value) in entries)
              Padding(
                padding: const EdgeInsets.only(bottom: StudioSpace.xxs),
                child: Text(
                  '$label: $value',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            if (selectedColors.isNotEmpty)
              Wrap(
                spacing: StudioSpace.xxs,
                runSpacing: StudioSpace.xxs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    strings.preferredColors,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  for (final color in selectedColors) _colorChoice(color),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _colorChoice(String value) {
    final hex = RegExp(r'^#?([0-9a-fA-F]{6})$').firstMatch(value);
    if (hex == null) {
      return Chip(visualDensity: VisualDensity.compact, label: Text(value));
    }
    return Tooltip(
      message: value,
      child: CircleAvatar(
        radius: 9,
        backgroundColor: Color(
          0xFF000000 | int.parse(hex.group(1)!, radix: 16),
        ),
      ),
    );
  }
}

class _ScanPainter extends CustomPainter {
  _ScanPainter(this.animation, this.colors, {required this.animated})
    : super(repaint: animation);

  final Animation<double> animation;
  final StudioColors colors;
  final bool animated;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = colors.gold.withValues(alpha: .18)
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 32) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var y = 0.0; y < size.height; y += 32) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final x = size.width * (animated ? animation.value : .5);
    final scan = Paint()
      ..shader = LinearGradient(
        colors: [
          colors.blue.withValues(alpha: 0),
          colors.blue.withValues(alpha: .36),
          colors.gold.withValues(alpha: .64),
          colors.blue.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromLTWH(x - 24, 0, 48, size.height));
    canvas.drawRect(Rect.fromLTWH(x - 24, 0, 48, size.height), scan);
    canvas.drawLine(
      Offset(x, 0),
      Offset(x, size.height),
      Paint()
        ..color = colors.gold.withValues(alpha: .78)
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _ScanPainter oldDelegate) =>
      animated != oldDelegate.animated || colors != oldDelegate.colors;
}
