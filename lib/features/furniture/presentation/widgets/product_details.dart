import '../../domain/entities/furniture_request.dart';
import '../../domain/entities/furniture_product_details.dart';

import 'dart:typed_data';

import '../manager/product_details_cubit.dart';

import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/widgets/studio_motion.dart';
import '../../domain/entities/furniture_catalog.dart';
import 'furniture_skeletons.dart';
import 'product_image.dart';
import 'product_loading_overlay.dart';

/// The catalog and visual search share the same product-details journey.
Future<void> showProductDetails(
  BuildContext context,
  ProductDetailsCubit Function() createDetails,
  Future<Uint8List> Function(String) loadImage,
  FurnitureProduct product,
) async {
  final actions = createDetails();
  var loadingVisible = true;
  late final OverlayEntry loading;
  void closeLoading() {
    if (loadingVisible) {
      loadingVisible = false;
      loading.remove();
      loading.dispose();
    }
  }

  loading = OverlayEntry(
    builder: (_) => ProductLoadingOverlay(
      onCancel: () {
        actions.cancel();
        closeLoading();
      },
    ),
  );
  Overlay.of(context).insert(loading);
  try {
    final detail = await actions.load(product.id);
    closeLoading();
    if (!context.mounted || detail == null) return;
    final variants = detail.variants;
    var selected = detail.selected;
    Future<FurniturePage>? similar;
    await showModalBottomSheet<void>(
      context: context,
      sheetAnimationStyle: StudioMotion.enabled(context)
          ? const AnimationStyle(
              duration: StudioMotion.reveal,
              reverseDuration: StudioMotion.quick,
            )
          : AnimationStyle.noAnimation,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setState) {
          final strings = AppLocalizations.of(context);
          final ar = Directionality.of(context) == TextDirection.rtl;
          final images = selected.images ?? detail.images;
          final price = selected.price ?? product.price;
          Future<FurniturePage> loadSimilar() =>
              actions.similar(selected.category!, selected.type);
          return SafeArea(
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height * .85,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            detail.name ?? product.name,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        IconButton(
                          tooltip: strings.closeLabel,
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    if (images.isNotEmpty)
                      SizedBox(
                        height: 160,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: images.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (_, index) => InkWell(
                            onTap: () => showDialog<void>(
                              context: context,
                              animationStyle: StudioMotion.enabled(context)
                                  ? const AnimationStyle(
                                      duration: StudioMotion.quick,
                                      reverseDuration: StudioMotion.quick,
                                    )
                                  : AnimationStyle.noAnimation,
                              builder: (context) => Dialog.fullscreen(
                                child: SafeArea(
                                  child: Column(
                                    children: [
                                      Align(
                                        alignment:
                                            AlignmentDirectional.centerEnd,
                                        child: IconButton(
                                          tooltip: strings.closeLabel,
                                          icon: const Icon(Icons.close),
                                          onPressed: () =>
                                              Navigator.pop(context),
                                        ),
                                      ),
                                      Expanded(
                                        child: InteractiveViewer(
                                          minScale: 1,
                                          maxScale: 4,
                                          child: Center(
                                            child: ProductImage(
                                              path: images[index],
                                              loadImage: loadImage,
                                              height:
                                                  MediaQuery.sizeOf(context)
                                                      .shortestSide -
                                                  32,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            child: ProductImage(
                              path: images[index],
                              loadImage: loadImage,
                              height: 160,
                            ),
                          ),
                        ),
                      ),
                    if (variants.length > 1)
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final variant in variants)
                            ChoiceChip(
                              label: Text(variant.label),
                              selected:
                                  identical(variant, selected) ||
                                  variant.id == selected.id,
                              onSelected: (_) => setState(() {
                                selected = variant;
                                similar = null;
                              }),
                            ),
                        ],
                      ),
                    Text('${price.toStringAsFixed(2)} EGP'),
                    for (final entry in <ProductInformation, String>{
                      ProductInformation.description: ar
                          ? 'الوصف'
                          : 'Description',
                      ProductInformation.specifications: ar
                          ? 'المواصفات'
                          : 'Specifications',
                      ProductInformation.materials: strings.designMaterials,
                      ProductInformation.dimensions: ar
                          ? 'الأبعاد'
                          : 'Dimensions',
                      ProductInformation.goodToKnow: ar
                          ? 'معلومات إضافية'
                          : 'Good to know',
                      ProductInformation.care: ar
                          ? 'العناية'
                          : 'Care instructions',
                    }.entries)
                      if (selected.information[entry.key]
                              ?.toString()
                              .trim()
                              .isNotEmpty ==
                          true) ...[
                        const SizedBox(height: 12),
                        Text(
                          entry.value,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        SelectableText(
                          selected.information[entry.key].toString(),
                        ),
                      ],
                    if (selected.url?.isNotEmpty == true)
                      SelectableText(selected.url!),
                    if (FurnitureFields.categoryIds.contains(selected.category))
                      ExpansionTile(
                        title: Text(ar ? 'منتجات مشابهة' : 'Similar products'),
                        onExpansionChanged: (open) {
                          if (open && similar == null) {
                            setState(() => similar = loadSimilar());
                          }
                        },
                        children: [
                          if (similar != null)
                            FutureBuilder<FurniturePage>(
                              future: similar,
                              builder: (context, snapshot) {
                                if (snapshot.hasError) {
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        ar ? 'المنتجات المشابهة غير متاحة.' : 'Similar products are unavailable.',
                                      ),
                                      TextButton(
                                        onPressed: () => setState(
                                          () => similar = loadSimilar(),
                                        ),
                                        child: Text(strings.retryLabel),
                                      ),
                                    ],
                                  );
                                }
                                final page = snapshot.data;
                                if (page == null) {
                                  return const FurnitureProductsSkeleton(
                                    count: 2,
                                  );
                                }
                                return Column(
                                  children: [
                                    for (final item in page.products.where(
                                      (item) => item.id != product.id,
                                    ))
                                      ListTile(
                                        title: Text(item.name),
                                        subtitle: Text(
                                          '${item.price.toStringAsFixed(2)} EGP',
                                        ),
                                        onTap: () => showProductDetails(
                                          context,
                                          createDetails,
                                          loadImage,
                                          item,
                                        ),
                                      ),
                                  ],
                                );
                              },
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  } catch (error) {
    closeLoading();
    if (actions.cancelled) return;
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            Directionality.of(context) == TextDirection.rtl
                ? 'تفاصيل المنتج غير متاحة.'
                : 'Product details are unavailable.',
          ),
        ),
      );
    }
  } finally {
    closeLoading();
    await actions.close();
  }
}
