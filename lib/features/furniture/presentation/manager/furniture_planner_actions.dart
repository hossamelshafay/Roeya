part of 'furniture_cubit.dart';

extension FurniturePlannerActions on FurnitureCubit {
  void _publishPlanner() => _publish(work: state.work, failure: state.failure);

  Future<void> persistPlanner() {
    final snapshot = List<FurniturePlannerItem>.of(_planner);
    _plannerWrites = _plannerWrites.then((_) async {
      try {
        await _plannerStore?.write(snapshot);
        _plannerFailure = null;
      } catch (error) {
        _plannerFailure = ErrorHandler.handle(error);
      }
      _publishPlanner();
    });
    return _plannerWrites;
  }

  void addEstimateToPlanner() {
    if (_estimate == null || _category == null) return;
    _addPlanner(
      FurniturePlannerItem(
        id: 'estimate-${_category!.id}-${_estimate!.price}',
        quantity: _quantity,
        title: _category!.name,
        price: _estimate!.price,
        estimated: true,
      ),
    );
  }

  void addProductToPlanner(FurnitureProduct product) => _addPlanner(
    FurniturePlannerItem(
      id: product.id,
      title: product.name,
      price: product.price,
      estimated: false,
    ),
  );
  void _addPlanner(FurniturePlannerItem item) {
    final i = _planner.indexWhere((x) => x.id == item.id);
    if (i >= 0) {
      final next = _planner[i].quantity + item.quantity;
      if (next > 999) return;
      _planner[i] = _planner[i].copyWith(quantity: next);
    } else {
      if (_planner.length >= 200) return;
      _planner.add(item);
    }
    _publishPlanner();
    persistPlanner();
  }

  void changePlannerQuantity(String id, int delta) {
    final i = _planner.indexWhere((x) => x.id == id);
    if (i < 0) return;
    final count = _planner[i].quantity + delta;
    if (count > 999) return;
    if (count <= 0) {
      _planner.removeAt(i);
    } else {
      _planner[i] = _planner[i].copyWith(quantity: count);
    }
    _publishPlanner();
    persistPlanner();
  }

  void clearPlanner() {
    _planner.clear();
    _publishPlanner();
    persistPlanner();
  }

  void removePlannerItem(String id) {
    _planner.removeWhere((item) => item.id == id);
    _publishPlanner();
    persistPlanner();
  }
}
