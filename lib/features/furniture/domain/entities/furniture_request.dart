import '../../../../core/utils/measurement_input.dart';

abstract final class FurnitureFields {
  static const categoryIds = {
    'sofas_armchairs',
    'beds_mattresses',
    'tables_chairs',
    'storage_organization',
    'office_furniture',
    'kitchen_furniture',
    'bathroom_furniture',
    'outdoor_furniture',
    'kids_furniture',
    'lighting',
    'rugs_textiles',
    'home_decor',
  };
  static const dimensions = ['width', 'depth', 'height'];
  static const optionKeys = {
    'subcategory': 'subcategories',
    'furniture_type': 'furniture_types',
    'material': 'materials',
    'secondary_material': 'materials',
    'upholstery_material': 'upholstery_materials',
    'finish_type': 'finish_types',
    'color': 'colors',
    'product_range': 'product_ranges',
    'configuration': 'configurations',
    'bed_size': 'bed_sizes',
    'mattress_firmness': 'mattress_firmnesses',
    'n_seats': 'n_seats_options',
    'n_doors': 'n_doors_options',
    'n_drawers': 'n_drawers_options',
    'n_shelves': 'n_shelves_options',
    'n_pieces': 'n_pieces_options',
  };
}

class FurnitureRequest {
  FurnitureRequest(
    this.category,
    Map<String, Object> selections,
    Map<String, String> centimetres, {
    required this.hasStorage,
  }) : selections = Map.unmodifiable(selections),
       centimetres = Map.unmodifiable(centimetres);
  final String category;
  final Map<String, Object> selections;
  final Map<String, String> centimetres;
  final bool hasStorage;

  Map<String, Object> toJson() {
    if (!FurnitureFields.categoryIds.contains(category)) {
      throw const FormatException('Unknown catalog category.');
    }
    final payload = <String, Object>{
      'category': category,
      if (hasStorage) 'has_storage': true,
    };
    for (final entry in selections.entries) {
      if (!FurnitureFields.optionKeys.containsKey(entry.key)) {
        throw const FormatException('Unknown furniture option.');
      }
      final value = entry.value;
      if (entry.key.startsWith('n_')
          ? value is! int || value < 0
          : value is! String || value.trim().isEmpty) {
        throw const FormatException('Invalid furniture option.');
      }
      payload[entry.key] = value;
    }
    for (final name in FurnitureFields.dimensions) {
      final input = centimetres[name]?.trim();
      if (input == null || input.isEmpty) continue;
      final value = MeasurementInput.positive(input);
      if (value == null) throw const FormatException('Invalid dimension.');
      payload[name] = value / 2.54;
    }
    return payload;
  }
}
