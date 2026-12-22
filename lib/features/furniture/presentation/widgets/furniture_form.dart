import '../../../../core/widgets/studio_select.dart';

import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/measurement_input.dart';
import '../../../../core/widgets/studio_controls.dart';
import '../../domain/entities/furniture_request.dart';

import 'package:roeya/features/furniture/presentation/manager/furniture_cubit.dart';

class FurnitureForm extends StatelessWidget {
  const FurnitureForm({super.key, required this.state, required this.cubit});
  final FurnitureState state;
  final FurnitureCubit cubit;

  @override
  Widget build(BuildContext context) {
    final filter = state.filters!;
    final strings = AppLocalizations.of(context);
    final arabic = Directionality.of(context) == TextDirection.rtl;
    final fields = FurnitureFields.optionKeys.keys.where(
      (field) =>
          (field == 'subcategory' ||
              field == 'product_range' ||
              filter.relevant.contains(field) ||
              (field == 'secondary_material' &&
                  filter.relevant.contains('material'))) &&
          filter.values(field).isNotEmpty,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                arabic ? 'الكمية' : 'Quantity',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            IconButton(
              tooltip: arabic ? 'تقليل الكمية' : 'Decrease quantity',
              icon: const Icon(Icons.remove_circle_outline),
              onPressed: state.busy || state.quantity <= 1
                  ? null
                  : () => cubit.setQuantity(state.quantity - 1),
            ),
            Text(state.quantity.toString()),
            IconButton(
              tooltip: arabic ? 'زيادة الكمية' : 'Increase quantity',
              icon: const Icon(Icons.add_circle_outline),
              onPressed: state.busy || state.quantity >= 999
                  ? null
                  : () => cubit.setQuantity(state.quantity + 1),
            ),
          ],
        ),
        TextButton(
          onPressed: state.busy ? null : cubit.clearFilters,
          child: Text(arabic ? 'مسح الفلاتر' : 'Clear filters'),
        ),
        for (final field in fields)
          Padding(
            padding: const EdgeInsets.only(bottom: StudioSpace.xs),
            child: StudioSelect<Object>(
              key: ValueKey((state.category?.id, field, state.filterRevision)),
              label: _label(strings, field),
              icon: Icons.chair_outlined,
              value: state.selections[field],
              options: [
                StudioOption('', strings.anyOption),
                for (final option in filter.values(field))
                  StudioOption(
                    option,
                    arabic
                        ? (filter.labels[FurnitureFields
                                  .optionKeys[field]]?[option.toString()] ??
                              option.toString())
                        : option.toString(),
                    color: studioOptionColor(option.toString()),
                  ),
              ],
              onChanged: state.busy
                  ? null
                  : (value) =>
                        cubit.selectOption(field, value == '' ? null : value),
            ),
          ),
        if (filter.relevant.contains('dimensions')) ...[
          if (filter.rangeCm case final range?)
            Padding(
              padding: const EdgeInsets.only(bottom: StudioSpace.xs),
              child: Text(
                '${strings.catalogSize} ${range.$1.toStringAsFixed(1)}–${range.$2.toStringAsFixed(1)} ${strings.unitCm}',
              ),
            ),
          for (final name in FurnitureFields.dimensions)
            Padding(
              padding: const EdgeInsets.only(bottom: StudioSpace.xs),
              key: ValueKey((state.filterRevision, name)),
              child: TextFormField(
                key: ValueKey((state.category?.id, name)),
                initialValue: state.dimensions[name],
                enabled: !state.busy,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: _label(strings, name),
                  suffixText: strings.unitCm,
                ),
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: (value) =>
                    value == null ||
                        value.trim().isEmpty ||
                        MeasurementInput.positive(value) != null
                    ? null
                    : strings.positiveNumber,
                onChanged: (value) => cubit.setDimension(name, value),
              ),
            ),
        ],
        if (filter.relevant.contains('has_storage') && filter.hasStorage)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(strings.hasStorage),
            value: state.hasStorage,
            onChanged: state.busy ? null : cubit.setStorage,
          ),
        StudioButton(
          label: strings.estimatePrice,
          busy: state.work == FurnitureWork.estimate,
          onPressed: state.busy
              ? null
              : () {
                  FocusScope.of(context).unfocus();
                  cubit.estimate();
                },
        ),
        const SizedBox(height: StudioSpace.xs),
        StudioButton(
          label: Directionality.of(context) == TextDirection.rtl
              ? 'تصفح الكتالوج'
              : 'Browse catalog',
          outlined: true,
          onPressed: state.busy ? null : cubit.browseCatalog,
        ),
      ],
    );
  }

  String _label(AppLocalizations strings, String field) => switch (field) {
    'subcategory' => strings.subcategory,
    'furniture_type' => strings.furnitureType,
    'material' => strings.material,
    'secondary_material' => strings.secondaryMaterial,
    'upholstery_material' => strings.upholstery,
    'finish_type' => strings.finish,
    'color' => strings.colorLabel,
    'product_range' => strings.productRange,
    'configuration' => strings.configuration,
    'bed_size' => strings.bedSize,
    'mattress_firmness' => strings.firmness,
    'n_seats' => strings.seats,
    'n_doors' => strings.doors,
    'n_drawers' => strings.drawers,
    'n_shelves' => strings.shelves,
    'n_pieces' => strings.pieces,
    'width' => strings.widthLabel,
    'depth' => strings.depthLabel,
    'height' => strings.heightLabel,
    _ => throw ArgumentError.value(field),
  };
}
