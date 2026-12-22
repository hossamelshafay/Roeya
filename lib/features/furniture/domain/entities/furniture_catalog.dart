class FurnitureCategory {
  const FurnitureCategory(
    this.id,
    this.name,
    this.arabic,
    this.image,
    this.count,
  );
  final String id, name, arabic, image;
  final int count;
}

class FurnitureFilters {
  const FurnitureFilters(
    this.relevant,
    this.options,
    this.labels,
    this.hasStorage,
    this.rangeCm,
  );
  final Set<String> relevant;
  final Map<String, List<Object>> options;
  final Map<String, Map<String, String>> labels;
  final bool hasStorage;
  final (double, double)? rangeCm;

  List<Object> values(String field) => options[field] ?? const [];
}

class FurnitureEstimate {
  const FurnitureEstimate(this.price, this.currency, this.note);
  final double price;
  final String currency, note;
}

class FurnitureProduct {
  const FurnitureProduct(
    this.id,
    this.name,
    this.image,
    this.price,
    this.specs,
    this.arabicSpecs, {
    this.category = '',
    this.categoryAr = '',
  });
  final String id, name, image, specs, arabicSpecs, category, categoryAr;
  final double price;
}

class FurniturePage {
  const FurniturePage(
    this.products,
    this.nextOffset,
    this.hasMore,
    this.fallbackUsed,
  );
  final List<FurnitureProduct> products;
  final int nextOffset;
  final bool hasMore, fallbackUsed;
}

class FurniturePlannerItem {
  const FurniturePlannerItem({
    required this.id,
    required this.title,
    required this.price,
    required this.estimated,
    this.quantity = 1,
  });
  final String id, title;
  final double price;
  final bool estimated;
  final int quantity;

  FurniturePlannerItem copyWith({int? quantity}) => FurniturePlannerItem(
    id: id,
    title: title,
    price: price,
    estimated: estimated,
    quantity: quantity ?? this.quantity,
  );
}

enum FurnitureSort {
  match('match'),
  priceAsc('price_asc'),
  priceDesc('price_desc'),
  closest('closest_price');

  const FurnitureSort(this.id);
  final String id;
}
