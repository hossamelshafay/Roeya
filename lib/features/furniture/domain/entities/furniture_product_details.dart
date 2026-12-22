enum ProductInformation {
  description,
  specifications,
  materials,
  dimensions,
  goodToKnow,
  care,
}

final class FurnitureProductDetails {
  const FurnitureProductDetails({
    this.name,
    this.selected = const FurnitureVariant(),
    this.variants = const [],
    this.images = const [],
  });

  final String? name;
  final FurnitureVariant selected;
  final List<FurnitureVariant> variants;
  final List<String> images;
}

final class FurnitureVariant {
  const FurnitureVariant({
    this.id,
    this.label = '',
    this.category,
    this.type,
    this.price,
    this.images,
    this.url,
    this.information = const {},
  });

  final String? id, category, type, url;
  final String label;
  final double? price;
  final List<String>? images;
  final Map<ProductInformation, String> information;
}
