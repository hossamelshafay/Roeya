import '../../../../core/widgets/studio_select.dart';

import 'package:material_ui/material_ui.dart';

/// A preset or exact numeric value, backed by the same draft field.
class MeasurementChoice extends StatefulWidget {
  const MeasurementChoice({
    super.key,
    required this.label,
    required this.values,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final List<String> values;
  final String? value;
  final ValueChanged<String> onChanged;
  @override
  State<MeasurementChoice> createState() => _MeasurementChoiceState();
}

class _MeasurementChoiceState extends State<MeasurementChoice> {
  bool custom = false;
  @override
  Widget build(BuildContext context) {
    final ar = Directionality.of(context) == TextDirection.rtl;
    final value = widget.value;
    final exact = custom || value != null && !widget.values.contains(value);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          StudioSelect<String>(
            label: widget.label,
            icon: Icons.straighten_rounded,
            value: exact ? 'custom' : value,
            options: [
              StudioOption('', ar ? 'غير محدد' : 'Unspecified'),
              for (final v in widget.values) StudioOption(v, v),
              StudioOption(
                'custom',
                ar ? 'قيمة دقيقة' : 'Exact value',
                icon: Icons.edit_outlined,
              ),
            ],
            onChanged: (v) {
              setState(() => custom = v == 'custom');
              if (!custom) widget.onChanged(v);
            },
          ),
          if (exact)
            TextFormField(
              initialValue: value,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: ar ? 'القيمة الدقيقة' : 'Exact value',
              ),
              onChanged: widget.onChanged,
            ),
        ],
      ),
    );
  }
}
