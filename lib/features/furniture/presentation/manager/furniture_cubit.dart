import 'package:roeya/core/utils/request_cancellation.dart';

import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:roeya/core/errors/error_handler.dart';
import 'package:roeya/core/errors/failures.dart';
import 'package:roeya/features/furniture/presentation/manager/furniture_state.dart';
export 'package:roeya/features/furniture/presentation/manager/furniture_state.dart';
import 'package:roeya/features/furniture/data/repos/furniture_repo.dart';
import 'package:roeya/features/furniture/data/repos/planner_repo.dart';
import 'package:roeya/features/furniture/domain/entities/furniture_catalog.dart';
import 'package:roeya/features/furniture/domain/entities/furniture_request.dart';

import 'product_details_cubit.dart';

part 'furniture_planner_actions.dart';
part 'furniture_recommendation_actions.dart';

class FurnitureCubit extends Cubit<FurnitureState> {
  FurnitureCubit(this._repository, {this._plannerStore})
    : super(const FurnitureState()) {
    try {
      _planner.addAll(_plannerStore?.read() ?? []);
    } catch (error) {
      _plannerFailure = ErrorHandler.handle(error);
    }
    _publish();
  }
  final FurnitureRepository _repository;

  Future<Uint8List> productImage(String path) => _repository.image(path);

  ProductDetailsCubit createProductDetails() =>
      ProductDetailsCubit(_repository);
  final PlannerRepository? _plannerStore;
  Failure? _plannerFailure;
  Future<void> _plannerWrites = Future.value();

  List<FurnitureCategory> _categories = [];
  FurnitureCategory? _category;
  FurnitureFilters? _filters;
  final _choices = <String, Object>{};
  final _dimensions = <String, String>{};
  int _quantity = 1, _filterRevision = 0;
  void setQuantity(int value) {
    if (state.busy || value < 1 || value > 999) return;
    _quantity = value;
    _publish();
  }

  bool _hasStorage = false;
  FurnitureRequest? _estimatedRequest;
  FurnitureEstimate? _estimate;
  final _products = <String, FurnitureProduct>{};
  final _planner = <FurniturePlannerItem>[];
  int _offset = 0;
  bool _hasMore = false, _fallback = false;
  bool _catalogBrowsing = false;
  FurnitureRequest? _catalogRequest;
  FurnitureSort _sort = FurnitureSort.match;
  RequestCancellation? _token;

  void _publish({FurnitureWork work = FurnitureWork.idle, Failure? failure}) {
    if (isClosed) return;
    emit(
      FurnitureState(
        categories: List.unmodifiable(_categories),
        category: _category,
        filters: _filters,
        selections: Map.unmodifiable(_choices),
        dimensions: Map.unmodifiable(_dimensions),
        hasStorage: _hasStorage,
        quantity: _quantity,
        filterRevision: _filterRevision,
        estimate: _estimate,
        products: List.unmodifiable(_products.values),
        hasMore: _hasMore,
        fallback: _fallback,
        sort: _sort,
        work: work,
        failure: failure,
        planner: List.unmodifiable(_planner),
        catalogBrowsing: _catalogBrowsing,
        plannerFailure: _plannerFailure,
      ),
    );
  }

  Future<void> _run(
    FurnitureWork work,
    Future<void> Function(RequestCancellation token) action,
  ) async {
    _token?.cancel();
    final token = _token = RequestCancellation();
    _publish(work: work);
    try {
      await action(token);
      if (_current(token)) _publish();
    } catch (error) {
      if (_current(token)) _publish(failure: ErrorHandler.handle(error));
    }
  }

  bool _current(RequestCancellation token) =>
      !isClosed && identical(_token, token) && !token.isCancelled;

  Future<void> load() => _run(FurnitureWork.catalog, (token) async {
    final result = await _repository.categories(token);
    if (_current(token)) _categories = result;
  });

  Future<void> selectCategory(FurnitureCategory category) async {
    _category = category;
    _filters = null;
    _choices.clear();
    _dimensions.clear();
    _quantity = 1;
    _filterRevision++;
    _hasStorage = false;
    _clearEstimate();
    await reloadFilters();
  }

  Future<void> reloadFilters() async {
    final category = _category;
    if (category == null) return;
    await _run(FurnitureWork.filters, (token) async {
      final result = await _repository.filters(
        category.id,
        _choices['subcategory'] as String?,
        _choices['furniture_type'] as String?,
        token,
      );
      if (!_current(token)) return;
      _filters = result;
      _choices.removeWhere((key, value) => !result.values(key).contains(value));
      if (!result.hasStorage) _hasStorage = false;
    });
  }

  void selectOption(String key, Object? value) {
    if (state.busy ||
        (value != null && _filters?.values(key).contains(value) != true)) {
      return;
    }
    _clearEstimate();
    if (value == null) {
      _choices.remove(key);
    } else {
      _choices[key] = value;
    }
    if (key == 'subcategory' || key == 'furniture_type') {
      final subcategory = _choices['subcategory'];
      final type = key == 'furniture_type' ? _choices[key] : null;
      _choices
        ..clear()
        ..addAll({'subcategory': ?subcategory, 'furniture_type': ?type});
      reloadFilters();
    } else {
      _publish();
    }
  }

  void setDimension(String name, String value) {
    if (state.busy || !FurnitureFields.dimensions.contains(name)) return;
    _dimensions[name] = value;
    _clearEstimate();
    _publish();
  }

  void setStorage(bool value) {
    if (state.busy || _filters?.hasStorage != true) return;
    _hasStorage = value;
    _clearEstimate();
    _publish();
  }

  Future<void> clearFilters() async {
    if (state.busy) return;
    _choices.clear();
    _dimensions.clear();
    _quantity = 1;
    _filterRevision++;
    _hasStorage = false;
    _clearEstimate();
    await reloadFilters();
  }

  void _clearEstimate() {
    _catalogBrowsing = false;
    _catalogRequest = null;
    _estimate = null;
    _estimatedRequest = null;
    _resetPages();
  }

  Future<void> browseCatalog() async {
    final category = _category;
    final filters = _filters;
    if (state.busy || category == null || filters == null) return;
    try {
      final request = FurnitureRequest(
        category.id,
        _choices,
        _dimensions,
        hasStorage: _hasStorage,
      );
      request.toJson();
      _clearEstimate();
      _catalogRequest = request;
      _catalogBrowsing = true;
      _hasMore = true;
      await loadMore();
    } on FormatException {
      _publish(
        failure: const Failure.validation(message: 'Invalid catalog filters.'),
      );
    }
  }

  void _resetPages() {
    _products.clear();
    _offset = 0;
    _hasMore = false;
    _fallback = false;
  }

  Future<void> estimate() async {
    final category = _category;
    if (state.busy || category == null || _filters == null) return;
    final request = FurnitureRequest(
      category.id,
      _choices,
      _dimensions,
      hasStorage: _hasStorage,
    );
    try {
      request.toJson();
    } on FormatException {
      _publish(
        failure: const Failure.validation(
          message: 'Invalid furniture dimensions.',
        ),
      );
      return;
    }
    _clearEstimate();
    await _run(FurnitureWork.estimate, (token) async {
      final result = await _repository.predict(request, token);
      if (!_current(token)) return;
      _estimate = result;
      _estimatedRequest = request;
      _hasMore = true;
    });
    if (identical(request, _estimatedRequest)) await loadMore();
  }

  @override
  Future<void> close() {
    _token?.cancel();
    return super.close();
  }
}
