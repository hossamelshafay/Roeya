import 'package:roeya/core/utils/request_cancellation.dart';

import '../../domain/entities/classification_failure.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'package:roeya/core/errors/error_handler.dart';
import 'package:roeya/core/errors/failures.dart';
import 'package:roeya/core/services/android_media_service.dart';
import 'package:roeya/core/utils/image_payload.dart';
import 'package:roeya/features/classification/data/repos/classification_repo.dart';
import 'package:roeya/features/classification/domain/entities/style_prediction.dart';

part 'classification_state.dart';

@injectable
class ClassificationCubit extends Cubit<ClassificationState> {
  ClassificationCubit(this._repository, this._media)
    : super(const ClassificationState());
  final ClassificationRepository _repository;
  final AndroidMediaService _media;
  RequestCancellation? _token;

  Future<void> pick() async {
    if (state.busy) return;
    final previous = state.image;
    emit(ClassificationState(image: previous, busy: true));
    try {
      final bytes = await _media.pickImage();
      final image = bytes == null ? previous : ImagePayload(bytes);
      if (image?.kind == ImageKind.gif) {
        throw const FormatException('Use JPEG, PNG or WebP.');
      }
      if (!isClosed) {
        emit(ClassificationState(image: image));
      }
    } catch (error) {
      if (!isClosed) {
        emit(
          ClassificationState(
            image: previous,
            invalidImage: error is FormatException,
            failure: ErrorHandler.handle(error),
          ),
        );
      }
    }
  }

  Future<void> classify() async {
    final image = state.image;
    if (image == null || state.busy) return;
    final token = _token = RequestCancellation();
    emit(ClassificationState(image: image, busy: true, analyzing: true));
    try {
      final prediction = await _repository.classify(image, token);
      if (!isClosed && identical(_token, token)) {
        _token = null;
        emit(ClassificationState(image: image, prediction: prediction));
      }
    } catch (error) {
      if (isClosed || !identical(_token, token)) return;
      _token = null;
      final classified = error is ClassificationFailure ? error : null;
      final code = classified?.code;
      emit(
        ClassificationState(
          image: image,
          unavailable: code == 'STYLE_ANALYSIS_UNAVAILABLE',
          invalidImage: code == 'INVALID_IMAGE',
          analysisError: code,
          failure: classified?.failure ?? ErrorHandler.handle(error),
        ),
      );
    }
  }

  void cancel() {
    _token?.cancel();
    _token = null;
    if (!isClosed) emit(ClassificationState(image: state.image));
  }

  @override
  Future<void> close() {
    _token?.cancel();
    return super.close();
  }
}
