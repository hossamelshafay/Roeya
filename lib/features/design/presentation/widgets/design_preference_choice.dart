import '../../../../core/widgets/studio_select.dart';

import 'package:material_ui/material_ui.dart';

import '../../domain/entities/design_input.dart';

class DesignPreferenceChoice extends StatefulWidget {
  const DesignPreferenceChoice({
    super.key,
    required this.input,
    required this.field,
    required this.title,
    required this.values,
    required this.multiple,
    required this.label,
    required this.onChange,
  });
  final DesignInput input;
  final DesignField field;
  final String title;
  final List<Map> values;
  final bool multiple;
  final String Function(Map) label;
  final void Function(DesignField, String) onChange;
  @override
  State<DesignPreferenceChoice> createState() => _DesignPreferenceChoiceState();
}

class _DesignPreferenceChoiceState extends State<DesignPreferenceChoice> {
  bool _exactArea = false;
  @override
  Widget build(BuildContext context) {
    final ar = Directionality.of(context) == TextDirection.rtl;
    final input = widget.input,
        field = widget.field,
        title = widget.title,
        values = widget.values,
        multiple = widget.multiple,
        label = widget.label,
        onChange = widget.onChange;

    if (values.isEmpty) return const SizedBox.shrink();
    if (!multiple) {
      final selected = input.text(field);
      final labels = {
        for (final option in values) option['value'].toString(): label(option),
      };
      final area = field == DesignField.areaRange;
      final exact =
          area && (_exactArea || input.text(DesignField.area) != null);
      if (area) labels['__exact'] = ar ? 'مساحة دقيقة' : 'Exact area';
      if (selected != null) labels.putIfAbsent(selected, () => selected);
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          children: [
            StudioSelect<String>(
              label: title,
              value: exact ? '__exact' : selected,
              icon: switch (field) {
                DesignField.areaRange => Icons.square_foot_rounded,
                DesignField.space => Icons.weekend_outlined,
                DesignField.condition => Icons.home_work_outlined,
                DesignField.mood => Icons.spa_outlined,
                DesignField.capacity => Icons.people_outline,
                _ => Icons.tune_rounded,
              },
              options: [
                StudioOption('', ar ? 'غير محدد' : 'Unspecified'),
                for (final option in labels.entries)
                  StudioOption(option.key, option.value),
              ],
              onChanged: (v) {
                if (area) {
                  setState(() => _exactArea = v == '__exact');
                  onChange(DesignField.area, '');
                }
                onChange(field, v == '__exact' ? '' : v);
              },
            ),
            if (area && (exact || input.text(DesignField.area) != null))
              TextFormField(
                initialValue: input.text(DesignField.area),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: ar ? 'المساحة بالمتر المربع' : 'Area in m²',
                ),
                onChanged: (v) => onChange(DesignField.area, v),
              ),
          ],
        ),
      );
    }
    final selected = (input.text(field) ?? '')
        .split(RegExp('[,،]'))
        .map((x) => x.trim())
        .toSet();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final option in values)
                FilterChip(
                  avatar: studioOptionColor(option['value'].toString()) != null
                      ? CircleAvatar(
                          backgroundColor: studioOptionColor(
                            option['value'].toString(),
                          ),
                          radius: 11,
                        )
                      : null,
                  label: Text(label(option)),
                  selected: selected.contains(option['value']),
                  onSelected: (active) {
                    final value = option['value'].toString();
                    final next = {...selected}..remove('');
                    if (active) {
                      next.add(value);
                    } else {
                      next.remove(value);
                    }
                    onChange(field, next.join(', '));
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}
