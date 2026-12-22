import '../../domain/entities/furniture_product_details.dart';

import 'package:roeya/core/utils/request_cancellation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repos/furniture_repo.dart';
import '../../domain/entities/furniture_catalog.dart';
import '../../domain/entities/furniture_request.dart';

part 'product_details_state.dart';

class ProductDetailsCubit extends Cubit<ProductDetailsState> {
  ProductDetailsCubit(this._repository) : super(ProductDetailsState.initial);

  final FurnitureRepository _repository;
  final _token = RequestCancellation();
  bool get cancelled => _token.isCancelled;

  Future<FurnitureProductDetails?> load(String id) async {
    if (state != ProductDetailsState.initial) return null;
    emit(ProductDetailsState.loading);
    try {
      final detail = await _repository.product(id, _token);
      if (cancelled || isClosed) return null;
      emit(ProductDetailsState.ready);
      return detail;
    } catch (_) {
      if (cancelled || isClosed) return null;
      emit(ProductDetailsState.error);
      rethrow;
    }
  }

  Future<FurniturePage> similar(String category, String? furnitureType) =>
      _repository.recommend(
        FurnitureRequest(
          category,
          {'furniture_type': ?furnitureType},
          const {},
          hasStorage: false,
        ),
        null,
        0,
        FurnitureSort.match,
        _token,
      );

  void cancel() {
    _token.cancel();
    if (!isClosed) emit(ProductDetailsState.cancelled);
  }

  @override
  Future<void> close() {
    _token.cancel();
    return super.close();
  }
}
