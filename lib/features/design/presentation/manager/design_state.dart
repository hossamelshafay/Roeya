part of 'design_cubit.dart';

enum DesignStep { type, images, style, details }

enum DesignFeedback {
  incomplete,
  invalidImage,
  mediaError,
  saved,
  cancelled,
  missingReferences,
}

class DesignState {
  const DesignState(
    this.step,
    this.input, {
    this.result,
    this.generating = false,
    this.mediaBusy = false,
    this.feedback,
    this.failure,
  });

  final DesignStep step;
  final DesignInput input;
  final DesignResult? result;
  final bool generating, mediaBusy;
  final DesignFeedback? feedback;
  final Failure? failure;
}
