import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/image_payload.dart';
import '../../../../core/widgets/studio_motion.dart';
import 'design_blueprint_painter.dart';

class DesignImageReveal extends StatefulWidget {
  const DesignImageReveal({
    super.key,
    required this.image,
    required this.semanticLabel,
  });

  final ImagePayload image;
  final String semanticLabel;

  @override
  State<DesignImageReveal> createState() => _DesignImageRevealState();
}

class _DesignImageRevealState extends State<DesignImageReveal>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _reveal;
  AppLifecycleState _lifecycle = AppLifecycleState.resumed;
  bool _decoded = false;
  bool _failed = false;
  bool _decodeScheduled = false;
  bool _failureScheduled = false;
  bool _motionAllowed = true;
  bool _tickerEnabled = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reveal = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 960),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motionAllowed = StudioMotion.enabled(context);
    _tickerEnabled = TickerMode.valuesOf(context).enabled;
    _syncReveal();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycle = state;
    _syncReveal();
  }

  void _syncReveal() {
    if (!_motionAllowed) {
      _reveal.stop();
      _reveal.value = _decoded ? 1 : .58;
    } else if (!_tickerEnabled ||
        _lifecycle != AppLifecycleState.resumed ||
        _failed) {
      _reveal.stop();
    } else if (_decoded) {
      if (!_reveal.isAnimating && !_reveal.isCompleted) _reveal.forward();
    } else if (!_reveal.isAnimating) {
      _reveal.repeat();
    }
  }

  void _imageDecoded() {
    if (_decoded || _decodeScheduled) return;
    _decodeScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _decodeScheduled = false;
      _reveal.stop();
      setState(() => _decoded = true);
      if (_motionAllowed &&
          _tickerEnabled &&
          _lifecycle == AppLifecycleState.resumed) {
        _reveal.forward(from: 0);
      } else {
        _reveal.value = 1;
      }
    });
  }

  void _imageFailed() {
    if (_failed || _failureScheduled) return;
    _failureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _failureScheduled = false;
      setState(() => _failed = true);
      _reveal.stop();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _reveal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = StudioColors.of(context);
    final strings = AppLocalizations.of(context);
    final blueprint = CustomPaint(
      painter: DesignBlueprintPainter(
        _reveal,
        colors,
        animated: _motionAllowed,
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(StudioSpace.heroRadius),
      child: RepaintBoundary(
        child: AspectRatio(
          aspectRatio: 4 / 3,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_failed)
                ColoredBox(
                  color: colors.sunken,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.broken_image_outlined,
                          color: colors.muted,
                          semanticLabel: strings.renderFailed,
                        ),
                        const SizedBox(height: StudioSpace.xs),
                        Text(strings.renderFailed),
                      ],
                    ),
                  ),
                ),
              if (!_failed)
                AnimatedBuilder(
                  animation: _reveal,
                  child: Image.memory(
                    widget.image.bytes,
                    fit: BoxFit.cover,
                    semanticLabel: widget.semanticLabel,
                    frameBuilder: (context, child, frame, synchronous) {
                      if (synchronous || frame != null) _imageDecoded();
                      return child;
                    },
                    errorBuilder: (context, error, stackTrace) {
                      _imageFailed();
                      return const SizedBox.expand();
                    },
                  ),
                  builder: (context, image) {
                    final progress = _decoded ? _reveal.value : 0.0;
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        if (!_decoded || progress < 1)
                          Opacity(
                            opacity: _decoded ? 1 - progress : 1,
                            child: blueprint,
                          ),
                        if (_decoded)
                          Positioned.fill(
                            child: ClipRect(
                              clipper: _RevealClipper(progress),
                              child: Opacity(opacity: progress, child: image),
                            ),
                          )
                        else
                          Positioned.fill(
                            child: Opacity(opacity: 0, child: image),
                          ),
                      ],
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RevealClipper extends CustomClipper<Rect> {
  const _RevealClipper(this.progress);

  final double progress;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(
    0,
    size.height * (1 - progress),
    size.width,
    size.height * progress,
  );

  @override
  bool shouldReclip(covariant _RevealClipper oldClipper) =>
      progress != oldClipper.progress;
}
