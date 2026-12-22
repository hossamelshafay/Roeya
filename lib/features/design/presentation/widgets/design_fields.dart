import 'measurement_choice.dart';

import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/interior_styles.dart';
import '../../../../core/utils/measurement_input.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_controls.dart';
import '../../domain/entities/design_input.dart';

import 'package:roeya/features/design/presentation/manager/design_cubit.dart';

import 'design_studio_options.dart' show designStyleLabel;
import 'original_design_options.dart';

class DesignFields extends StatefulWidget {
  const DesignFields({super.key, required this.state, required this.cubit});
  final DesignState state;
  final DesignCubit cubit;

  @override
  State<DesignFields> createState() => _DesignFieldsState();
}

class _DesignFieldsState extends State<DesignFields> {
  DesignState get state => widget.state;
  DesignCubit get cubit => widget.cubit;
  final _controllers = <(ProjectType?, DesignField), TextEditingController>{};

  @override
  void didUpdateWidget(covariant DesignFields oldWidget) {
    super.didUpdateWidget(oldWidget);
    for (final entry in _controllers.entries) {
      if (entry.key.$1 != state.input.type) continue;
      final text = state.input.fields[entry.key.$2] ?? '';
      if (entry.value.text != text) {
        entry.value.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
      }
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final type = state.input.type;
    final prefix = switch (state.step) {
      DesignStep.style => _styles(strings),
      _ => const <Widget>[],
    };
    final fields = switch (state.step) {
      DesignStep.style when state.input.style == 'Other' => [
        (DesignField.customStyle, strings.customStyleLabel),
      ],
      DesignStep.details => [
        (DesignField.name, strings.projectName),

        (DesignField.budget, strings.designBudget),
        if (type != ProjectType.residential)
          (DesignField.brand, strings.brandName),
        (DesignField.ceilingHeight, strings.ceilingHeight),
        if (type == ProjectType.residential)
          (DesignField.users, strings.numberOfUsers),
        if (type != ProjectType.residential)
          (DesignField.equipment, strings.equipmentRequirements),
        if (type == ProjectType.administrative)
          (DesignField.workStyle, strings.workStyle),
        if (type == ProjectType.commercial)
          (DesignField.targetCustomers, strings.targetCustomers),
        (DesignField.inspiration, strings.personalInspiration),
        (DesignField.requirements, strings.designNotes),
      ],
      _ => const <(DesignField, String)>[],
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...prefix,

        for (final (field, label) in fields) ...[
          if (const {
            DesignField.ceilingHeight,
            DesignField.users,
            DesignField.budget,
          }.contains(field))
            MeasurementChoice(
              key: ValueKey((type, field)),
              label: label,
              value: state.input.text(field),
              onChanged: (v) => cubit.change(field, v),
              values: switch (field) {
                DesignField.budget => const [
                  '25000',
                  '50000',
                  '100000',
                  '250000',
                  '500000',
                  '1000000',
                ],
                DesignField.users => const ['1', '2', '3', '4', '5', '6', '8'],
                _ => const ['2.5', '2.8', '3', '3.5', '4', '5'],
              },
            )
          else
            Padding(
              padding: const EdgeInsets.only(bottom: StudioSpace.xs),
              child: TextFormField(
                key: ValueKey((state.step, type, field)),
                controller: _controllers.putIfAbsent(
                  (type, field),
                  () => TextEditingController(text: state.input.fields[field]),
                ),
                onChanged: (value) => cubit.change(field, value),
                decoration: InputDecoration(labelText: label),
                textInputAction: field == DesignField.requirements
                    ? TextInputAction.newline
                    : TextInputAction.next,
                keyboardType:
                    const {
                      DesignField.area,
                      DesignField.budget,
                      DesignField.ceilingHeight,
                      DesignField.users,
                    }.contains(field)
                    ? const TextInputType.numberWithOptions(decimal: true)
                    : field == DesignField.requirements
                    ? TextInputType.multiline
                    : TextInputType.text,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: (value) =>
                    (field == DesignField.area ||
                            field == DesignField.budget) &&
                        (value?.trim().isNotEmpty ?? false) &&
                        MeasurementInput.positive(value!) == null
                    ? strings.positiveNumber
                    : null,
                maxLength: field == DesignField.requirements ? 1500 : 180,
                maxLines: field == DesignField.requirements ? 3 : 1,
                buildCounter: (
                  _, {
                  required currentLength,
                  required isFocused,
                  maxLength,
                }) => null,
              ),
            ),
          if (field == DesignField.name)
            OriginalDesignOptions(state: state, cubit: cubit),
        ],
      ],
    );
  }

  List<Widget> _styles(AppLocalizations strings) => [
    Wrap(
      spacing: StudioSpace.xs,
      runSpacing: StudioSpace.xxs,
      children: [
        for (final style in <String?>[
          null,
          ...InteriorStyle.values.map((style) => style.apiLabel),
          'Other',
        ])
          StudioChoice(
            label: designStyleLabel(strings, style),
            selected: state.input.style == style,
            onSelected: (_) => cubit.selectStyle(style),
          ),
      ],
    ),
    const SizedBox(height: StudioSpace.s),
  ];
}
