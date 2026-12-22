import 'package:roeya/core/utils/request_cancellation.dart';

import 'dart:typed_data';

import '../../domain/entities/visual_search_result.dart';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/error_handler.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/services/android_media_service.dart';
import '../../../../core/utils/image_payload.dart';
import '../../data/repos/furniture_repo.dart';

import 'product_details_cubit.dart';

export '../../domain/entities/visual_search_result.dart' show VisualSearchIssue;

part 'visual_search_state.dart';

class VisualSearchCubit extends Cubit<VisualSearchState> {
  VisualSearchCubit(this._repository, this._media)
    : super(const VisualSearchState());

  final FurnitureRepository _repository;

  Future<Uint8List> productImage(String path) => _repository.image(path);

  ProductDetailsCubit createProductDetails() =>
      ProductDetailsCubit(_repository);
  final AndroidMediaService _media;
  RequestCancellation? _token;
  bool _picking = false;
  int _photoRevision = 0;

  Future<void> pick() async {
    if (_picking || state.busy) return;
    _picking = true;
    final revision = _photoRevision;
    try {
      final bytes = await _media.pickImage();
      if (isClosed || revision != _photoRevision || bytes == null) return;
      final kind = ImageKind.detect(bytes);
      if (kind == ImageKind.gif) {
        throw const FormatException('Use JPG, PNG or WebP.');
      }
      emit(
        VisualSearchState(bytes: bytes.asUnmodifiableView(), mime: kind.mime),
      );
    } catch (error) {
      if (!isClosed && revision == _photoRevision) {
        emit(state.withResult(failure: ErrorHandler.handle(error)));
      }
    } finally {
      _picking = false;
    }
  }

  void remove() {
    if (state.busy) return;
    _photoRevision++;
    emit(const VisualSearchState());
  }

  Future<void> selectClass(String? value) async {
    if (state.busy) return;
    emit(state.withResult(selectedClass: value));
    await search();
  }

  Future<void> search({bool more = false}) async {
    final bytes = state.bytes;
    if (bytes == null || state.busy || _picking) return;
    final previous = state.data;
    final token = _token = RequestCancellation();
    emit(state.withResult(busy: true));
    try {
      final result = await _repository.visualSearch(
        bytes,
        state.mime,
        token,
        offset: more ? previous?.matches.length ?? 0 : 0,
        selectedClass: state.selectedClass,
      );
      if (!_current(token)) return;
      emit(
        state.withResult(
          data: more && previous != null ? result.after(previous) : result,
        ),
      );
    } on VisualSearchFailure catch (error) {
      if (!_current(token)) return;
      emit(
        state.withResult(
          failure: error.failure,
          issue: error.issue,
          english: error.english,
          arabic: error.arabic,
          data: error.issue == VisualSearchIssue.validation
              ? const VisualSearchResult()
              : null,
        ),
      );
    } catch (error) {
      if (_current(token)) {
        emit(state.withResult(failure: ErrorHandler.handle(error)));
      }
    } finally {
      if (_current(token)) _token = null;
    }
  }

  bool _current(RequestCancellation token) =>
      !isClosed && identical(token, _token) && !token.isCancelled;

  void cancel() {
    _token?.cancel();
    _token = null;
    emit(state.withResult());
  }

  @override
  Future<void> close() {
    _token?.cancel();
    return super.close();
  }
}
