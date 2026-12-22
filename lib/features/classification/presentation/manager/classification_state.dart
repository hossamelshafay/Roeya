part of 'classification_cubit.dart';

class ClassificationState {
  const ClassificationState({
    this.image,
    this.prediction,
    this.busy = false,
    this.analyzing = false,
    this.unavailable = false,
    this.invalidImage = false,
    this.failure,
    this.analysisError,
  });
  final ImagePayload? image;
  final StylePrediction? prediction;
  final bool busy, analyzing, unavailable, invalidImage;
  final Failure? failure;
  final String? analysisError;
}
