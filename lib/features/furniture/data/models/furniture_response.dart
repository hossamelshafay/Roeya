import '../../../../core/network/response_fields.dart';
import '../../domain/entities/furniture_catalog.dart';
import '../../domain/entities/furniture_request.dart';

String _text(Object? value) => value is String ? value : '';

abstract final class FurnitureResponse {
  static List<FurnitureCategory> categories(Map<String, dynamic> data) =>
      jsonArray(data['categories'])
          .map((item) {
            final row = jsonObject(item);
            return FurnitureCategory(
              requiredText(row['id']),
              requiredText(row['name']),
              _text(row['name_ar']),
              _text(row['image_url']),
              nonnegativeNumber(row['product_count']).toInt(),
            );
          })
          .toList(growable: false);

  static FurnitureFilters filters(Map<String, dynamic> data) {
    final labels = <String, Map<String, String>>{};
    if (data['labels_ar'] case final Map<String, dynamic> groups) {
      for (final group in groups.entries) {
        if (group.value case final Map<String, dynamic> items) {
          labels[group.key] = {
            for (final item in items.entries)
              if (item.value is String) item.key: item.value as String,
          };
        }
      }
    }
    final range = data['dimension_range'];
    return FurnitureFilters(
      jsonArray(data['relevant_fields']).whereType<String>().toSet(),
      {
        for (final option in FurnitureFields.optionKeys.entries)
          option.key: (data[option.value] as List<dynamic>? ?? const [])
              .whereType<Object>()
              .where(
                (value) => option.key.startsWith('n_')
                    ? value is int
                    : value is String,
              )
              .toList(growable: false),
      },
      labels,
      data['has_storage_available'] == true,
      range is Map<String, dynamic>
          ? (
              nonnegativeNumber(range['min']) * 2.54,
              nonnegativeNumber(range['max']) * 2.54,
            )
          : null,
    );
  }

  static FurnitureEstimate estimate(Map<String, dynamic> data) =>
      FurnitureEstimate(
        nonnegativeNumber(data['predicted_price_egp']),
        requiredText(data['currency']),
        _text(data['price_note']),
      );

  static FurniturePage page(Map<String, dynamic> data, int offset) {
    final products = jsonArray(data['recommendations'])
        .map((item) {
          final row = jsonObject(item);
          return FurnitureProduct(
            requiredText(row['product_id']),
            requiredText(row['name']),
            _text(row['image_url']),
            nonnegativeNumber(row['price_egp']),
            _text(row['specifications']),
            _text(row['specifications_ar']),
            category: _text(row['category']),
            categoryAr: _text(row['category_ar']),
          );
        })
        .toList(growable: false);
    if (data['offset'] != offset ||
        (data['has_more'] == true && products.isEmpty)) {
      throw const FormatException('Invalid recommendation page.');
    }
    return FurniturePage(
      products,
      offset + products.length,
      data['has_more'] == true,
      data['fallback_used'] == true,
    );
  }
}
