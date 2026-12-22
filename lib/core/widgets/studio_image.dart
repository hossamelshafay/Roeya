import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'studio_feedback.dart';
import 'studio_motion.dart';

class StudioImage extends StatelessWidget {
  const StudioImage({
    super.key,
    required this.image,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.width,
    this.height,
    this.cacheWidth,
    this.cacheHeight,
    this.semanticLabel,
    this.excludeFromSemantics = false,
    this.errorBuilder,
  });

  factory StudioImage.asset(
    String asset, {
    Key? key,
    BoxFit fit = BoxFit.cover,
    AlignmentGeometry alignment = Alignment.center,
    double? width,
    double? height,
    int? cacheWidth,
    int? cacheHeight,
    String? semanticLabel,
    bool excludeFromSemantics = false,
    ImageErrorWidgetBuilder? errorBuilder,
  }) => StudioImage(
    key: key,
    image: AssetImage(asset),
    fit: fit,
    alignment: alignment,
    width: width,
    height: height,
    cacheWidth: cacheWidth,
    cacheHeight: cacheHeight,
    semanticLabel: semanticLabel,
    excludeFromSemantics: excludeFromSemantics,
    errorBuilder: errorBuilder,
  );

  factory StudioImage.memory(
    Uint8List bytes, {
    Key? key,
    BoxFit fit = BoxFit.cover,
    AlignmentGeometry alignment = Alignment.center,
    double? width,
    double? height,
    int? cacheWidth,
    int? cacheHeight,
    String? semanticLabel,
    bool excludeFromSemantics = false,
    ImageErrorWidgetBuilder? errorBuilder,
  }) => StudioImage(
    key: key,
    image: MemoryImage(bytes),
    fit: fit,
    alignment: alignment,
    width: width,
    height: height,
    cacheWidth: cacheWidth,
    cacheHeight: cacheHeight,
    semanticLabel: semanticLabel,
    excludeFromSemantics: excludeFromSemantics,
    errorBuilder: errorBuilder,
  );

  final ImageProvider<Object> image;
  final BoxFit fit;
  final AlignmentGeometry alignment;
  final double? width, height;
  final int? cacheWidth, cacheHeight;
  final String? semanticLabel;
  final bool excludeFromSemantics;
  final ImageErrorWidgetBuilder? errorBuilder;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<StudioColors>() ?? StudioColors.light;
    final provider = cacheWidth == null && cacheHeight == null
        ? image
        : ResizeImage(image, width: cacheWidth, height: cacheHeight);
    return Image(
      key: ValueKey(provider),
      image: provider,
      fit: fit,
      alignment: alignment,
      width: width,
      height: height,
      semanticLabel: semanticLabel,
      excludeFromSemantics: excludeFromSemantics,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded) return child;
        return _ImageFrame(
          ready: frame != null,
          placeholderHeight: height ?? 96,
          child: child,
        );
      },
      errorBuilder:
          errorBuilder ??
          (context, error, stackTrace) => ColoredBox(
            color: colors.sunken,
            child: Center(
              child: Icon(
                Icons.broken_image_outlined,
                color: colors.muted,
                semanticLabel: semanticLabel,
              ),
            ),
          ),
    );
  }
}

class _ImageFrame extends StatefulWidget {
  const _ImageFrame({
    required this.ready,
    required this.child,
    required this.placeholderHeight,
  });

  final bool ready;
  final Widget child;
  final double placeholderHeight;

  @override
  State<_ImageFrame> createState() => _ImageFrameState();
}

class _ImageFrameState extends State<_ImageFrame> {
  bool _loaded = false;
  bool _revealScheduled = false;

  @override
  Widget build(BuildContext context) {
    if (widget.ready && !_loaded && !_revealScheduled) {
      _revealScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _revealScheduled = false;
        if (widget.ready) setState(() => _loaded = true);
      });
    }
    final colors =
        Theme.of(context).extension<StudioColors>() ?? StudioColors.light;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        if (!_loaded)
          Positioned.fill(
            child: ColoredBox(
              color: colors.sunken,
              child: SkeletonImage(height: widget.placeholderHeight),
            ),
          ),
        AnimatedOpacity(
          opacity: _loaded ? 1 : 0,
          duration: StudioMotion.duration(context, StudioMotion.quick),
          curve: StudioMotion.ease,
          child: widget.child,
        ),
      ],
    );
  }
}
