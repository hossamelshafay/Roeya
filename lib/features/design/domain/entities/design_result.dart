import '../../../../core/utils/image_payload.dart';

enum DesignImageStatus { ready, unavailable, denied, quota, invalid, failed }

class DesignResult {
  const DesignResult({
    required this.conceptAvailable,
    required this.fallbackConcept,
    required this.brief,
    required this.direction,
    required this.mood,
    required this.palette,
    required this.materials,
    required this.furniture,
    required this.lighting,
    required this.layout,
    required this.status,
    this.image,
    this.summary = '',
    this.prompt = '',
    this.negativePrompt = '',
    this.implementation = const [],
  });

  final bool conceptAvailable, fallbackConcept;
  final String brief, direction, mood;
  final List<(String, String)> palette;
  final List<String> materials, furniture, lighting, layout;
  final DesignImageStatus status;
  final ImagePayload? image;
  final String summary, prompt, negativePrompt;
  final List<String> implementation;
}
