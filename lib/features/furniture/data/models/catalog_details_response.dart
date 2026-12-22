import '../../../../core/network/response_fields.dart';
import '../../domain/entities/furniture_catalog.dart';
import '../../domain/entities/furniture_product_details.dart';
import '../../domain/entities/visual_search_result.dart';

abstract final class CatalogDetailsResponse {
  static FurnitureProductDetails product(Map<String, dynamic> data) =>
      FurnitureProductDetails(
        name: data['product_base_name']?.toString(),
        selected: switch (data['selected_variant']) {
          final Map variant => _variant(variant),
          _ => const FurnitureVariant(),
        },
        variants: List.unmodifiable(_rows(data['variants']).map(_variant)),
        images: List.unmodifiable(
          _rows(data['images'])
              .map((row) => row['image_url'])
              .whereType<String>(),
        ),
      );

  static VisualSearchResult search(Map<String, dynamic> data) =>
      VisualSearchResult(
        predicted: switch (data['predicted_class']) {
          final Map prediction => _prediction(prediction),
          _ => null,
        },
        alternatives: List.unmodifiable(
          _rows(data['top_predictions']).map(_prediction),
        ),
        activeClass: data['active_class']?.toString(),
        matches: List.unmodifiable(_rows(data['recommendations']).map(_match)),
        lowConfidence: data['low_confidence'] == true,
        hasMore: data['has_more'] == true,
      );

  static Iterable<Map> _rows(Object? value) =>
      value is List ? value.whereType<Map>() : const [];

  static VisualSearchPrediction _prediction(Map row) => VisualSearchPrediction(
    id: row['class_id']?.toString(),
    english: row['name_en']?.toString(),
    arabic: row['name_ar']?.toString(),
    label: row['label']?.toString(),
    confidence: (row['confidence'] as num?)?.toDouble(),
  );

  static VisualSearchMatch _match(Map row) => VisualSearchMatch(
    FurnitureProduct(
      requiredText(row['product_id']),
      row['name']?.toString() ?? '',
      row['image_url']?.toString() ?? '',
      nonnegativeNumber(row['price_egp']),
      row['specifications']?.toString() ?? '',
      row['specifications_ar']?.toString() ?? '',
    ),
    row['price_egp']?.toString() ?? '',
  );

  static FurnitureVariant _variant(Map row) {
    const fields = {
      ProductInformation.description: 'description',
      ProductInformation.specifications: 'specifications',
      ProductInformation.materials: 'materials_text',
      ProductInformation.dimensions: 'dimensions_display',
      ProductInformation.goodToKnow: 'good_to_know',
      ProductInformation.care: 'care_instructions',
    };
    return FurnitureVariant(
      id: row['product_id']?.toString(),
      label: (row['variant_label'] ?? row['product_id'] ?? '').toString(),
      category: row['ui_category_id'] is String ? row['ui_category_id'] : null,
      type: row['furniture_type'] is String ? row['furniture_type'] : null,
      price: row['price_egp'] is num
          ? (row['price_egp'] as num).toDouble()
          : null,
      images: switch (row['images']) {
        final List images => List.unmodifiable(images.whereType<String>()),
        _ => null,
      },
      url: row['product_url']?.toString(),
      information: Map.unmodifiable({
        for (final field in fields.entries)
          if (row[field.value] case final value?) field.key: value.toString(),
      }),
    );
  }
}
