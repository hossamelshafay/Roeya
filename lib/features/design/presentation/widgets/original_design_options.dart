import 'design_option_labels.dart';
import 'design_preference_choice.dart';
import 'design_options_skeleton.dart';

import 'design_palette_choices.dart';

import 'package:material_ui/material_ui.dart';

import '../../domain/entities/design_input.dart';

import 'package:roeya/features/design/presentation/manager/design_cubit.dart';

/// Values and translations extracted from the original project forms.
/// Display labels never replace the canonical values sent to the existing API.
class OriginalDesignOptions extends StatefulWidget {
  const OriginalDesignOptions({
    super.key,
    required this.state,
    required this.cubit,
  });
  final DesignState state;
  final DesignCubit cubit;

  @override
  State<OriginalDesignOptions> createState() => _OriginalDesignOptionsState();
}

class _OriginalDesignOptionsState extends State<OriginalDesignOptions> {
  DesignState get state => widget.state;
  DesignCubit get cubit => widget.cubit;

  late final _source = cubit.loadOptions();

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: _source,
    builder: (context, snapshot) {
      final ar = Directionality.of(context) == TextDirection.rtl;
      if (snapshot.hasError) {
        return Text(
          ar
              ? 'تعذر تحميل الخيارات الإضافية.'
              : 'Additional options could not be loaded.',
        );
      }
      final data = snapshot.data;
      if (data == null) return const DesignOptionsSkeleton();
      final input = state.input;
      final type = input.type!;
      final prefix = switch (type) {
        ProjectType.residential => 'res',
        ProjectType.commercial => 'com',
        ProjectType.administrative => 'adm',
        ProjectType.hospitality => 'hos',
      };
      final controls = ((data['forms'] as Map)[prefix] as List).cast<Map>();
      final translations =
          (data['translations'] as Map)[ar ? 'ar' : 'en'] as Map;
      String label(Map item) {
        final original = (item['text'] ?? item['value']).toString();
        final translated = translations[item['key']]?.toString();
        if (translated != null && translated.isNotEmpty) return translated;
        if (!ar) return original;
        return designOptionArabicLabels[original] ??
            original.replaceAll('m²', 'م²');
      }

      List<Map> options(String name) {
        final fields = controls.where((row) => row['name'] == name);
        return [
          for (final field in fields)
            if (field['kind'] == 'checkbox')
              {'value': field['value'], ...field['label'] as Map}
            else
              ...((field['options'] as List?) ?? []).cast<Map>(),
        ].where((row) => row['value']?.toString().isNotEmpty == true).toList();
      }

      Widget choices(
        DesignField field,
        String heading,
        List<Map> values, {
        bool multiple = false,
      }) => DesignPreferenceChoice(
        key: ValueKey((type, field)),
        input: input,
        field: field,
        title: heading,
        values: values,
        multiple: multiple,
        label: label,
        onChange: cubit.change,
      );
      String title(String en, String arabic) => ar ? arabic : en;
      final space = input.text(DesignField.space);
      final dynamicGroups = switch (type) {
        ProjectType.residential => [
          (
            'RES_FURNITURE_BY_ROOM',
            'RES_FURNITURE_AR',
            DesignField.furniture,
            title('Furniture', 'الأثاث'),
          ),
        ],
        ProjectType.commercial => [
          (
            'COM_EQUIPMENT_BY_TYPE',
            'COM_EQUIPMENT_AR',
            DesignField.furniture,
            title('Equipment', 'التجهيزات'),
          ),
          (
            'COM_ZONES_BY_TYPE',
            'COM_ZONES_AR',
            DesignField.zones,
            title('Functional zones', 'المناطق الوظيفية'),
          ),
        ],
        ProjectType.administrative => [
          (
            'ADM_EQUIPMENT_BY_TYPE',
            'ADM_EQUIPMENT_AR',
            DesignField.furniture,
            title('Equipment', 'التجهيزات'),
          ),
          (
            'ADM_ZONES_BY_TYPE',
            'ADM_ZONES_AR',
            DesignField.zones,
            title('Functional zones', 'المناطق الوظيفية'),
          ),
        ],
        ProjectType.hospitality => [
          (
            'HOS_FIXTURES_BY_TYPE',
            'HOS_FIXTURES_AR',
            DesignField.furniture,
            title('Furniture and fixtures', 'الأثاث والتجهيزات'),
          ),
          (
            'HOS_AMENITIES_BY_TYPE',
            'HOS_AMENITIES_AR',
            DesignField.zones,
            title('Amenities', 'المرافق'),
          ),
        ],
      };
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (field, name, heading) in [
            (
              DesignField.space,
              type == ProjectType.commercial ? 'businessType' : 'spaceType',
              type == ProjectType.commercial
                  ? title('Business type *', 'نوع النشاط *')
                  : title('Space type *', 'نوع المساحة *'),
            ),
            (
              DesignField.condition,
              'condition',
              title('Current condition', 'الحالة الحالية'),
            ),
            (
              DesignField.areaRange,
              'areaRange',
              title('Approximate area', 'المساحة التقريبية'),
            ),
            (DesignField.capacity, 'capacity', title('Capacity', 'السعة')),
            (
              DesignField.propertyTier,
              'propertyTier',
              title('Property tier', 'مستوى المنشأة'),
            ),
            (
              DesignField.targetGuests,
              'guestType',
              title('Guest type', 'نوع الضيوف'),
            ),
            (DesignField.mood, 'mood', title('Mood', 'الأجواء')),
          ])
            if (options(name).isNotEmpty)
              choices(field, heading, options(name)),
          for (final (field, name, heading) in [
            (DesignField.materials, 'materials', title('Materials', 'الخامات')),
            (
              DesignField.avoidColors,
              'avoidColors',
              title('Colors to avoid', 'ألوان يجب تجنبها'),
            ),
            (
              DesignField.preferences,
              'additionalPrefs',
              title('Preferences', 'التفضيلات'),
            ),
          ])
            if (options(name).isNotEmpty)
              choices(field, heading, options(name), multiple: true),
          if (type == ProjectType.residential &&
              ['Full Apartment', 'Villa'].contains(space))
            choices(
              DesignField.includedSpaces,
              title('Included spaces', 'المساحات المشمولة'),
              options('includedSpaces'),
              multiple: true,
            ),
          for (final (map, arabicMap, field, heading) in dynamicGroups)
            if ((data[map] as Map?)?[space] case final List values)
              choices(field, heading, [
                for (final value in values)
                  {
                    'value': value,
                    'text': ar
                        ? ((data[arabicMap] as Map?)?[value] ?? value)
                        : value,
                  },
              ], multiple: true),
          for (final (field, name, heading) in [
            (
              DesignField.lightPurpose,
              'lightPurpose_$prefix',
              title('Lighting purpose', 'غرض الإضاءة'),
            ),
            (
              DesignField.naturalLight,
              'naturalLight_$prefix',
              title('Natural light', 'الإضاءة الطبيعية'),
            ),
            (
              DesignField.lightTemperature,
              'lightTemp_$prefix',
              title('Light temperature', 'درجة حرارة الإضاءة'),
            ),
            (
              DesignField.lightFixtures,
              'fixtures_$prefix',
              title('Lighting fixtures', 'وحدات الإضاءة'),
            ),
          ])
            choices(
              field,
              heading,
              options(name),
              multiple: field == DesignField.lightFixtures,
            ),
          for (final (field, heading) in [
            (DesignField.dimensions, title('Room dimensions', 'أبعاد الغرفة')),
            if (type == ProjectType.commercial)
              (DesignField.capacity, title('Capacity', 'السعة')),
            if (type == ProjectType.administrative)
              (DesignField.company, title('Company', 'الشركة')),
            if (type != ProjectType.residential)
              (
                DesignField.brandColors,
                title('Brand colors', 'ألوان العلامة التجارية'),
              ),
            if (type == ProjectType.residential)
              (
                DesignField.furnitureOther,
                title('Other furniture', 'أثاث آخر'),
              ),
            if (type == ProjectType.hospitality)
              (
                DesignField.fixturesOther,
                title('Other fixtures', 'تجهيزات أخرى'),
              ),
          ])
            if (field == DesignField.brandColors)
              choices(field, heading, [
                for (final color in {
                  for (final p in (data['RES_PALETTES'] as List).cast<Map>())
                    ...(p['colors'] as List).cast<String>(),
                  ...?input.text(field)?.split(', ').where((v) => v.isNotEmpty),
                })
                  {'value': color, 'text': color},
              ], multiple: true)
            else
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TextFormField(
                  key: ValueKey((type, field)),
                  initialValue: input.text(field),
                  decoration: InputDecoration(labelText: heading),
                  onChanged: (value) => cubit.change(field, value),
                ),
              ),
          DesignPaletteChoices(
            palettes: (data['RES_PALETTES'] as List).cast<Map>(),
            selected: input.palette,
            onChanged: cubit.palette,
          ),
        ],
      );
    },
  );
}
