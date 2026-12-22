import 'package:equatable/equatable.dart';

import 'package:roeya/core/errors/failures.dart';
import 'package:roeya/features/furniture/domain/entities/furniture_catalog.dart';

enum FurnitureWork { idle, catalog, filters, estimate, recommendations }

class FurnitureState extends Equatable {
  const FurnitureState({
    this.categories = const [],
    this.category,
    this.filters,
    this.selections = const {},
    this.dimensions = const {},
    this.hasStorage = false,
    this.quantity = 1,
    this.filterRevision = 0,
    this.estimate,
    this.products = const [],
    this.hasMore = false,
    this.fallback = false,
    this.sort = FurnitureSort.match,
    this.work = FurnitureWork.idle,
    this.failure,
    this.planner = const [],
    this.catalogBrowsing = false,
    this.plannerFailure,
  });

  final List<FurnitureCategory> categories;
  final FurnitureCategory? category;
  final FurnitureFilters? filters;
  final Map<String, Object> selections;
  final Map<String, String> dimensions;
  final int quantity, filterRevision;
  final bool hasStorage, hasMore, fallback;
  final FurnitureEstimate? estimate;
  final List<FurnitureProduct> products;
  final FurnitureSort sort;
  final FurnitureWork work;
  final Failure? failure;
  final List<FurniturePlannerItem> planner;
  final bool catalogBrowsing;
  final Failure? plannerFailure;
  bool get busy => work != FurnitureWork.idle;
  double get estimatedTotal => planner
      .where((x) => x.estimated)
      .fold(0, (s, x) => s + x.price * x.quantity);
  double get catalogTotal => planner
      .where((x) => !x.estimated)
      .fold(0, (s, x) => s + x.price * x.quantity);
  @override
  List<Object?> get props => [
    categories,
    category,
    filters,
    selections,
    dimensions,
    hasStorage,
    quantity,
    filterRevision,
    estimate,
    products,
    hasMore,
    fallback,
    sort,
    work,
    failure,
    planner,
    catalogBrowsing,
    plannerFailure,
  ];
}
