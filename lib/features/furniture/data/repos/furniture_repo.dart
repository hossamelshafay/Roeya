import 'package:roeya/features/furniture/domain/entities/visual_search_result.dart';
import 'package:roeya/features/furniture/domain/entities/furniture_product_details.dart';
import 'package:roeya/core/utils/request_cancellation.dart';

import 'dart:typed_data';

import 'package:roeya/features/furniture/domain/entities/furniture_catalog.dart';
import 'package:roeya/features/furniture/domain/entities/furniture_request.dart';

abstract interface class FurnitureRepository {
  Future<List<FurnitureCategory>> categories(RequestCancellation token);
  Future<FurnitureFilters> filters(
    String category,
    String? subcategory,
    String? type,
    RequestCancellation token,
  );
  Future<FurnitureEstimate> predict(
    FurnitureRequest request,
    RequestCancellation token,
  );
  Future<FurniturePage> recommend(
    FurnitureRequest request,
    FurnitureEstimate? estimate,
    int offset,
    FurnitureSort sort,
    RequestCancellation token,
  );
  Future<Uint8List> image(String relative);
  Future<VisualSearchResult> visualSearch(
    Uint8List bytes,
    String mime,
    RequestCancellation token, {
    int offset = 0,
    String? selectedClass,
  });
  Future<FurnitureProductDetails> product(
    String identifier,
    RequestCancellation token,
  );
}
