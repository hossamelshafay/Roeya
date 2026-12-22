import 'dart:typed_data';

import '../../../../core/widgets/studio_select.dart';

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_controls.dart';
import '../../../../core/widgets/studio_feedback.dart';
import '../../domain/entities/furniture_catalog.dart';

import 'package:roeya/features/furniture/presentation/manager/furniture_cubit.dart';

import 'furniture_skeletons.dart';
import 'product_image.dart';

class FurnitureEstimateResults extends StatelessWidget {
  const FurnitureEstimateResults({
    super.key,
    required this.state,
    required this.estimate,
    required this.cubit,
    required this.loadImage,
    required this.onShowProduct,
  });
  final FurnitureState state;
  final FurnitureEstimate? estimate;
  final FurnitureCubit cubit;
  final Future<Uint8List> Function(String) loadImage;
  final Future<void> Function(BuildContext, FurnitureProduct) onShowProduct;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final arabic = Directionality.of(context) == TextDirection.rtl;
    final label = Theme.of(context).textTheme.titleLarge;
    final prices = NumberFormat.currency(
      locale: Localizations.localeOf(context).languageCode,
      name: estimate?.currency ?? 'EGP',
      symbol: estimate?.currency ?? 'EGP',
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (estimate case final estimate?) ...[
          StudioCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(strings.estimatedPrice),
                if (state.quantity > 1)
                  Text('${prices.format(estimate.price)} × ${state.quantity}'),
                Text(
                  prices.format(estimate.price * state.quantity),
                  style: label,
                ),
                if (estimate.note.isNotEmpty)
                  Text(arabic ? strings.egpCatalogNote : estimate.note),
              ],
            ),
          ),
        ],
        SizedBox(height: estimate == null ? StudioSpace.m : StudioSpace.xs),
        Text(strings.recommendedFurniture, style: label),
        const SizedBox(height: StudioSpace.xs),
        StudioSelect<FurnitureSort>(
          label: strings.sortLabel,
          icon: Icons.sort_rounded,
          value: state.sort,
          options: [
            for (final value in FurnitureSort.values)
              StudioOption(value, switch (value) {
                FurnitureSort.match => strings.sortMatch,
                FurnitureSort.priceAsc => strings.sortAscending,
                FurnitureSort.priceDesc => strings.sortDescending,
                FurnitureSort.closest => strings.sortClosest,
              }),
          ],
          onChanged: state.busy
              ? null
              : (value) {
                  cubit.sort(value);
                },
        ),
        if (state.fallback)
          Padding(
            padding: const EdgeInsets.only(top: StudioSpace.xs),
            child: Text(strings.recommendationFallback),
          ),
        const SizedBox(height: StudioSpace.xs),
        for (final product in state.products)
          Padding(
            padding: const EdgeInsets.only(bottom: StudioSpace.xs),
            child: StudioCard(
              onTap: () => onShowProduct(context, product),
              child: Row(
                children: [
                  ProductImage(
                    key: ValueKey(product.id),
                    path: product.image,
                    loadImage: loadImage,
                  ),
                  const SizedBox(width: StudioSpace.s),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        if (product.category.isNotEmpty)
                          Text(
                            arabic && product.categoryAr.isNotEmpty
                                ? product.categoryAr
                                : product.category,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        Text(
                          arabic && product.arabicSpecs.isNotEmpty
                              ? product.arabicSpecs
                              : product.specs,
                        ),
                        Text(prices.format(product.price)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (state.work == FurnitureWork.recommendations)
          FurnitureProductsSkeleton(count: state.products.isEmpty ? 3 : 2)
        else if (state.hasMore)
          StudioButton(
            label: state.failure == null
                ? strings.loadMore
                : strings.retryLabel,
            onPressed: cubit.loadMore,
          )
        else if (state.products.isEmpty)
          StudioStateBlock(
            status: StudioStatus.empty,
            title: strings.noRecommendations,
          ),
      ],
    );
  }
}
