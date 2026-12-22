part of 'furniture_cubit.dart';

extension FurnitureRecommendationActions on FurnitureCubit {
  Future<void> loadMore() async {
    final request = _estimatedRequest;
    final estimate = _estimate;
    final catalogRequest = _catalogRequest;
    final activeRequest = request ?? (_catalogBrowsing ? catalogRequest : null);
    if (state.busy ||
        !_hasMore ||
        activeRequest == null ||
        (estimate == null && !_catalogBrowsing)) {
      return;
    }
    await _run(FurnitureWork.recommendations, (token) async {
      final result = await _repository.recommend(
        activeRequest,
        estimate,
        _offset,
        _sort,
        token,
      );
      if (!_current(token)) return;
      for (final product in result.products) {
        _products[product.id] = product;
      }
      _offset = result.nextOffset;
      _hasMore = result.hasMore;
      _fallback = _fallback || result.fallbackUsed;
    });
  }

  Future<void> sort(FurnitureSort value) async {
    if (state.busy ||
        (_estimate == null && !_catalogBrowsing) ||
        _sort == value) {
      return;
    }
    _sort = value;
    _resetPages();
    _hasMore = true;
    await loadMore();
  }
}
