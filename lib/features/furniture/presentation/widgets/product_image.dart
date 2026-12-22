import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_image.dart';
import '../../../../core/widgets/studio_skeleton.dart';

class ProductImage extends StatefulWidget {
  const ProductImage({
    super.key,
    required this.path,
    required this.loadImage,
    this.height = 80,
  });
  final String path;
  final Future<Uint8List> Function(String) loadImage;
  final double height;

  @override
  State<ProductImage> createState() => _ProductImageState();
}

class _ProductImageState extends State<ProductImage> {
  Future<Uint8List>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ProductImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path ||
        oldWidget.loadImage != widget.loadImage) {
      _load();
    }
  }

  void _load() {
    _future = widget.path.isEmpty ? null : widget.loadImage(widget.path);
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: widget.height,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(StudioSpace.xs),
      child: ColoredBox(
        color: StudioColors.of(context).sunken,
        child: FutureBuilder<Uint8List>(
          future: _future,
          builder: (context, snapshot) {
            final bytes = snapshot.data;
            if (snapshot.connectionState == ConnectionState.waiting) {
              return SkeletonShimmer(
                borderRadius: BorderRadius.circular(StudioSpace.xs),
                child: SkeletonBox(
                  height: widget.height,
                  borderRadius: BorderRadius.circular(StudioSpace.xs),
                ),
              );
            }
            const placeholder = Center(child: Icon(Icons.chair_outlined));
            if (bytes == null) return placeholder;
            return StudioImage.memory(
              bytes,
              fit: BoxFit.contain,
              cacheWidth:
                  (widget.height * MediaQuery.devicePixelRatioOf(context))
                      .round()
                      .clamp(160, 1600)
                      .toInt(),
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => placeholder,
            );
          },
        ),
      ),
    ),
  );
}
