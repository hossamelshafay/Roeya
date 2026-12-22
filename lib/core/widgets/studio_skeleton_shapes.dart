part of 'studio_skeleton.dart';

class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 16,
    this.borderRadius = const BorderRadius.all(Radius.circular(StudioSpace.xs)),
  });

  final double? width;
  final double height;
  final BorderRadiusGeometry borderRadius;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: _studioSkeletonColors(context).sunken,
        borderRadius: borderRadius,
      ),
    ),
  );
}

class SkeletonText extends StatelessWidget {
  const SkeletonText({
    super.key,
    this.width,
    this.height = 14,
    this.lines = 1,
    this.spacing = StudioSpace.xxs,
  });

  final double? width;
  final double height;
  final int lines;
  final double spacing;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (var index = 0; index < lines; index++) ...[
        if (index > 0) SizedBox(height: spacing),
        FractionallySizedBox(
          widthFactor: index == lines - 1 ? .72 : 1,
          alignment: AlignmentDirectional.centerStart,
          child: SkeletonBox(width: width, height: height),
        ),
      ],
    ],
  );
}

class SkeletonAvatar extends StatelessWidget {
  const SkeletonAvatar({super.key, this.size = 48});

  final double size;

  @override
  Widget build(BuildContext context) => SkeletonBox(
    width: size,
    height: size,
    borderRadius: BorderRadius.circular(StudioSpace.pillRadius),
  );
}

class SkeletonImage extends StatelessWidget {
  const SkeletonImage({
    super.key,
    this.width,
    this.height = 120,
    this.borderRadius = const BorderRadius.all(
      Radius.circular(StudioSpace.cardRadius),
    ),
  });

  final double? width;
  final double height;
  final BorderRadiusGeometry borderRadius;

  @override
  Widget build(BuildContext context) =>
      SkeletonBox(width: width, height: height, borderRadius: borderRadius);
}

class SkeletonCard extends StatelessWidget {
  const SkeletonCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(StudioSpace.m),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = StudioColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(StudioSpace.cardRadius),
        border: Border.all(color: colors.line),
      ),
      padding: padding,
      child: child,
    );
  }
}

class SkeletonList extends StatelessWidget {
  const SkeletonList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.spacing = StudioSpace.s,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double spacing;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var index = 0; index < itemCount; index++) ...[
        if (index > 0) SizedBox(height: spacing),
        itemBuilder(context, index),
      ],
    ],
  );
}

class SkeletonGrid extends StatelessWidget {
  const SkeletonGrid({
    super.key,
    required this.itemCount,
    required this.columns,
    required this.itemBuilder,
    this.spacing = StudioSpace.s,
  });

  final int itemCount;
  final int columns;
  final IndexedWidgetBuilder itemBuilder;
  final double spacing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = (constraints.maxWidth - spacing * (columns - 1)) / columns;
      return Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: [
          for (var index = 0; index < itemCount; index++)
            SizedBox(width: width, child: itemBuilder(context, index)),
        ],
      );
    },
  );
}

class StudioSkeleton extends StatelessWidget {
  const StudioSkeleton({super.key, this.height = 80, this.animated = true});

  final double height;
  final bool animated;

  @override
  Widget build(BuildContext context) => SkeletonShimmer(
    animated: animated,
    child: SkeletonBox(
      height: height,
      borderRadius: BorderRadius.circular(StudioSpace.fieldRadius),
    ),
  );
}
