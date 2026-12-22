import '../../../../core/utils/image_payload.dart';
import '../../../../core/utils/measurement_input.dart';
import '../../../../core/constants/interior_styles.dart';

enum ProjectType { residential, commercial, administrative, hospitality }

enum DesignImageRole {
  space('spacePhoto'),
  reference('styleReference'),
  logo('brandLogo');

  const DesignImageRole(this.apiKey);
  final String apiKey;
}

enum DesignField {
  name,
  space,
  area,
  budget,
  brand,
  mood,
  requirements,
  customStyle,
  colors,
  avoidColors,
  ceilingHeight,
  users,
  condition,
  furniture,
  equipment,
  inspiration,
  workStyle,
  targetCustomers,
  targetGuests,
  areaRange,
  dimensions,
  capacity,
  propertyTier,
  company,
  brandColors,
  materials,
  includedSpaces,
  zones,
  lightPurpose,
  naturalLight,
  lightTemperature,
  lightFixtures,
  furnitureOther,
  fixturesOther,
  preferences,
}

class DesignInput {
  DesignInput({
    required this.type,
    required this.style,
    this.language = 'en',
    required Map<DesignField, String> fields,
    required List<String> palette,
    required Map<DesignImageRole, ImagePayload> images,
  }) : fields = Map.unmodifiable(fields),
       palette = List.unmodifiable(palette),
       images = Map.unmodifiable({
         for (final entry in images.entries)
           if (type != ProjectType.residential ||
               entry.key != DesignImageRole.logo)
             entry.key: entry.value,
       });

  final ProjectType? type;
  final String? style;
  final String language;
  final Map<DesignField, String> fields;
  final List<String> palette;
  final Map<DesignImageRole, ImagePayload> images;

  String? text(DesignField field) {
    final value = fields[field]?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  List<String> _colors(DesignField field) => (text(field) ?? '')
      .split(RegExp('[,،]'))
      .map((color) => color.trim())
      .where((color) => color.isNotEmpty)
      .toList(growable: false);

  double? _measurement(DesignField field) {
    final value = text(field);
    if (value == null) return null;
    return MeasurementInput.positive(value) ??
        (throw const FormatException('Invalid measurement.'));
  }

  bool get validDetails =>
      text(DesignField.space) != null &&
      [DesignField.area, DesignField.budget].every((field) {
        final value = text(field);
        return value == null || MeasurementInput.positive(value) != null;
      });

  Map<String, Object> toJson() {
    if (type == null || !validDetails) {
      throw const FormatException('Incomplete design request.');
    }
    final colors = {...palette, ..._colors(DesignField.colors)};
    final avoid = _colors(DesignField.avoidColors);
    return {
      'project_type': type!.name,
      'project_name':
          text(DesignField.name) ??
          '${text(DesignField.space)!}${style == null ? '' : ' $style'} Design',
      (type == ProjectType.commercial ? 'business_type' : 'space_type'): text(
        DesignField.space,
      )!,
      'area': ?_measurement(DesignField.area),
      'budget': ?_measurement(DesignField.budget),
      'brand_name': ?text(DesignField.brand),
      if (style == 'Other' && text(DesignField.customStyle) != null)
        'custom_style': text(DesignField.customStyle)!
      else if (style != null &&
          style != 'Other' &&
          !InteriorStyle.values.any((s) => s.apiLabel == style))
        'custom_style': style!
      else
        'interior_style': ?style,
      'mood': ?text(DesignField.mood),
      if (text(DesignField.requirements) != null ||
          text(DesignField.preferences) != null)
        'additional_prefs': [
          text(DesignField.requirements),
          text(DesignField.preferences),
        ].whereType<String>().join('\n'),
      for (final entry in const {
        DesignField.ceilingHeight: 'ceiling_height',
        DesignField.users: 'number_of_users',
        DesignField.condition: 'current_condition',
        DesignField.furniture: 'furniture_requirements',
        DesignField.equipment: 'equipment_other',
        DesignField.inspiration: 'personal_inspiration',
        DesignField.workStyle: 'work_style',
        DesignField.targetCustomers: 'target_customers',
        DesignField.targetGuests: 'target_guests',
        DesignField.areaRange: 'area_range',
        DesignField.dimensions: 'dimensions',
        DesignField.capacity: 'capacity',
        DesignField.propertyTier: 'property_tier',
        DesignField.company: 'company',
        DesignField.brandColors: 'brand_colors',
        DesignField.furnitureOther: 'furniture_other',
        DesignField.fixturesOther: 'fixtures_other',
      }.entries)
        entry.value: ?text(entry.key),
      if (colors.isNotEmpty) 'preferred_colors': colors.toList(),
      if (avoid.isNotEmpty) 'colors_to_avoid': avoid,
      for (final entry in const {
        DesignField.materials: 'materials',
        DesignField.includedSpaces: 'included_spaces',
        DesignField.zones: 'zones',
      }.entries)
        if (_colors(entry.key).isNotEmpty) entry.value: _colors(entry.key),
      if ([
        DesignField.lightPurpose,
        DesignField.naturalLight,
        DesignField.lightTemperature,
        DesignField.lightFixtures,
      ].any((field) => text(field) != null))
        'lighting': {
          'purpose': ?text(DesignField.lightPurpose),
          'natural_light': ?text(DesignField.naturalLight),
          'temperature': ?text(DesignField.lightTemperature),
          if (_colors(DesignField.lightFixtures).isNotEmpty)
            'fixtures': _colors(DesignField.lightFixtures),
        },
      'language': language,
      if (images.isNotEmpty)
        'uploads': {
          for (final entry in images.entries)
            entry.key.apiKey: entry.value.toDataUri(),
        },
    };
  }
}
