import '../../../../core/widgets/studio_select.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../../../core/errors/failure_localization.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_controls.dart';
import '../../../../core/widgets/studio_feedback.dart';
import '../../domain/entities/furniture_catalog.dart';

import 'package:roeya/features/furniture/presentation/manager/furniture_cubit.dart';

import '../widgets/furniture_form.dart';
import '../widgets/furniture_skeletons.dart';
import '../widgets/product_image.dart';
import '../widgets/product_details.dart';

import '../widgets/furniture_estimate_results.dart';

class FurnitureView extends StatelessWidget {
  const FurnitureView({super.key});

  Future<void> _showProduct(BuildContext context, FurnitureProduct product) {
    final cubit = context.read<FurnitureCubit>();
    return showProductDetails(
      context,
      cubit.createProductDetails,
      cubit.productImage,
      product,
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final cubit = context.read<FurnitureCubit>();
    final arabic = Directionality.of(context) == TextDirection.rtl;
    return SafeArea(
      bottom: false,
      child: BlocBuilder<FurnitureCubit, FurnitureState>(
        builder: (context, state) => SingleChildScrollView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom,
          ),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: StudioContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  strings.furnitureTitle,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: StudioSpace.s),
                StudioButton(
                  label: Directionality.of(context) == TextDirection.rtl
                      ? 'البحث بالصورة'
                      : 'Search by furniture image',
                  outlined: true,
                  onPressed: state.busy
                      ? null
                      : () =>
                            GoRouter.of(context)
                                .push('/furniture-visual-search'),
                ),
                const SizedBox(height: StudioSpace.s),
                if (state.plannerFailure != null) ...[
                  Text(
                    arabic
                        ? 'لم يتم حفظ المخطط على الجهاز.'
                        : 'Planner changes were not saved on this device.',
                  ),
                  TextButton(
                    onPressed: cubit.persistPlanner,
                    child: Text(strings.retryLabel),
                  ),
                ],
                if (state.failure case final failure?) ...[
                  StudioCard(
                    child: StudioStateBlock(
                      status: StudioStatus.error,
                      title: failure.localizedMessage(strings),
                      body: state.categories.isEmpty
                          ? strings.furniturePending
                          : null,
                      action: state.categories.isEmpty
                          ? StudioButton(
                              label: strings.retryLabel,
                              onPressed: cubit.load,
                            )
                          : state.category != null && state.filters == null
                          ? StudioButton(
                              label: strings.retryLabel,
                              onPressed: cubit.reloadFilters,
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: StudioSpace.s),
                ],
                if (state.work == FurnitureWork.catalog &&
                    state.categories.isEmpty)
                  const FurnitureCatalogSkeleton(),
                if (!state.busy &&
                    state.failure == null &&
                    state.categories.isEmpty)
                  StudioStateBlock(
                    status: StudioStatus.empty,
                    title: strings.nothingAvailable,
                  ),
                for (final category in state.categories)
                  if (state.category == null || state.category == category)
                    Padding(
                      padding: const EdgeInsets.only(bottom: StudioSpace.xs),
                      child: StudioCard(
                        selected: state.category == category,
                        onTap: state.busy || state.category == category
                            ? null
                            : () => cubit.selectCategory(category),
                        child: Row(
                          children: [
                            ProductImage(
                              path: category.image,
                              loadImage: cubit.productImage,
                              height: 54,
                            ),
                            const SizedBox(width: StudioSpace.s),
                            Expanded(
                              child: Text(
                                arabic && category.arabic.isNotEmpty
                                    ? category.arabic
                                    : category.name,
                              ),
                            ),
                            Text(
                              NumberFormat.decimalPattern(
                                Localizations.localeOf(context).languageCode,
                              ).format(category.count),
                            ),
                          ],
                        ),
                      ),
                    ),
                if (state.work == FurnitureWork.filters &&
                    state.category != null &&
                    state.filters == null)
                  const FurnitureFiltersSkeleton(),
                if (state.category != null) ...[
                  StudioSelect<FurnitureCategory>(
                    label: strings.furnitureCategory,
                    icon: Icons.category_outlined,
                    value: state.category,
                    options: [
                      for (final category in state.categories)
                        StudioOption(
                          category,
                          arabic && category.arabic.isNotEmpty
                              ? category.arabic
                              : category.name,
                        ),
                    ],
                    onChanged: state.busy
                        ? null
                        : (value) {
                            cubit.selectCategory(value);
                          },
                  ),
                  const SizedBox(height: StudioSpace.s),
                ],
                if (state.filters != null)
                  FurnitureForm(state: state, cubit: cubit),
                if (state.estimate != null || state.catalogBrowsing) ...[
                  const SizedBox(height: StudioSpace.l),
                  FurnitureEstimateResults(
                    state: state,
                    estimate: state.estimate,
                    cubit: cubit,
                    loadImage: cubit.productImage,
                    onShowProduct: _showProduct,
                  ),
                ],
                if (state.planner.isNotEmpty) ...[
                  const SizedBox(height: StudioSpace.l),
                  Text(
                    Directionality.of(context) == TextDirection.rtl
                        ? 'مخطط الأثاث'
                        : 'Furniture planner',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  for (final item in state.planner)
                    ListTile(
                      title: Text(item.title),
                      subtitle: Text(
                        '${item.price.toStringAsFixed(2)} EGP × ${item.quantity}',
                      ),
                      leading: IconButton(
                        onPressed: () =>
                            cubit.changePlannerQuantity(item.id, -1),
                        icon: const Icon(Icons.remove),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed: () =>
                                cubit.changePlannerQuantity(item.id, 1),
                            icon: const Icon(Icons.add),
                          ),
                          IconButton(
                            tooltip: arabic ? 'حذف العنصر' : 'Remove item',
                            onPressed: () => cubit.removePlannerItem(item.id),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ),
                  Text(
                    '${Directionality.of(context) == TextDirection.rtl ? 'الإجمالي التقديري' : 'Estimated total'}: ${state.estimatedTotal.toStringAsFixed(2)} EGP',
                  ),
                  Text(
                    '${Directionality.of(context) == TextDirection.rtl ? 'إجمالي المنتجات' : 'Catalog total'}: ${state.catalogTotal.toStringAsFixed(2)} EGP',
                  ),
                  TextButton(
                    onPressed: cubit.clearPlanner,
                    child: Text(
                      Directionality.of(context) == TextDirection.rtl
                          ? 'مسح المخطط'
                          : 'Clear planner',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
