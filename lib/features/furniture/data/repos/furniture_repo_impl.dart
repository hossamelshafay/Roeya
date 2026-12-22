import 'package:roeya/features/furniture/domain/entities/visual_search_result.dart';
import 'package:roeya/features/furniture/domain/entities/furniture_product_details.dart';
import 'package:roeya/core/network/dio_cancellation.dart';
import 'package:roeya/core/utils/request_cancellation.dart';

import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/errors/error_handler.dart';
import '../models/catalog_details_response.dart';

import 'package:injectable/injectable.dart';

import 'package:roeya/features/furniture/domain/entities/furniture_catalog.dart';
import 'package:roeya/features/furniture/domain/entities/furniture_request.dart';
import 'package:roeya/features/furniture/data/data_sources/furniture_data_source.dart';
import 'package:roeya/features/furniture/data/repos/furniture_repo.dart';

@LazySingleton(as: FurnitureRepository)
class FurnitureRepositoryImp implements FurnitureRepository {
  const FurnitureRepositoryImp(this._source);
  final FurnitureDataSource _source;

  @override
  Future<List<FurnitureCategory>> categories(RequestCancellation token) =>
      _source.categories(token.toDioToken());
  @override
  Future<FurnitureFilters> filters(
    String category,
    String? subcategory,
    String? type,
    RequestCancellation token,
  ) => _source.filters(category, subcategory, type, token.toDioToken());
  @override
  Future<FurnitureEstimate> predict(
    FurnitureRequest request,
    RequestCancellation token,
  ) => _source.predict(request, token.toDioToken());
  @override
  Future<FurniturePage> recommend(
    FurnitureRequest request,
    FurnitureEstimate? estimate,
    int offset,
    FurnitureSort sort,
    RequestCancellation token,
  ) => _source.recommend(request, estimate, offset, sort, token.toDioToken());
  @override
  Future<Uint8List> image(String relative) => _source.image(relative);
  @override
  Future<VisualSearchResult> visualSearch(
    Uint8List bytes,
    String mime,
    RequestCancellation token, {
    int offset = 0,
    String? selectedClass,
  }) async {
    try {
      return CatalogDetailsResponse.search(
        await _source.visualSearch(
          bytes,
          mime,
          token.toDioToken(),
          offset: offset,
          selectedClass: selectedClass,
        ),
      );
    } catch (error) {
      final response = error is DioException ? error.response : null;
      final body = response?.data;
      final issue = switch ((response?.statusCode, body)) {
        (422, Map()) => VisualSearchIssue.validation,
        (503, {'error_code': 'AUTH_UNAVAILABLE'}) =>
          VisualSearchIssue.accountUnavailable,
        (
          503,
          {
            'error_code':
                'VISUAL_SEARCH_UNAVAILABLE' ||
                'VISUAL_BUNDLE_INVALID' ||
                'DEPENDENCY_UNAVAILABLE',
          },
        ) =>
          VisualSearchIssue.modelUnavailable,
        _ => null,
      };
      throw VisualSearchFailure(
        ErrorHandler.handle(error),
        issue: issue,
        english: body is Map ? body['error']?.toString() : null,
        arabic: body is Map ? body['error_ar']?.toString() : null,
      );
    }
  }

  @override
  Future<FurnitureProductDetails> product(
    String identifier,
    RequestCancellation token,
  ) async => CatalogDetailsResponse.product(
    await _source.product(identifier, token.toDioToken()),
  );
}
