import 'package:roeya/core/utils/image_payload.dart';
import 'package:roeya/features/design/domain/entities/design_result.dart';

/// Durable metadata. Image bytes live in authenticated object storage.
class SavedProject {
  const SavedProject({
    required this.id,
    required this.title,
    required this.type,
    required this.result,
    required this.input,
    required this.updatedAt,
    this.favorite = false,
    this.imageExtension,
  });
  final String id, title, type;
  final DesignResult result;
  final Map<String, dynamic> input;
  final DateTime updatedAt;
  final bool favorite;
  final String? imageExtension;

  Map<String, dynamic> toJson() => {
    'title': title,
    'type': type,
    'favorite': favorite,
    'imageExtension': imageExtension,
    'input': input,
    'result': {
      'conceptAvailable': result.conceptAvailable,
      'fallbackConcept': result.fallbackConcept,
      'brief': result.brief,
      'direction': result.direction,
      'mood': result.mood,
      'summary': result.summary,
      'prompt': result.prompt,
      'negativePrompt': result.negativePrompt,
      'palette': [
        for (final (name, hex) in result.palette) [name, hex],
      ],
      'materials': result.materials,
      'furniture': result.furniture,
      'lighting': result.lighting,
      'layout': result.layout,
      'implementation': result.implementation,
      'status': result.status.name,
    },
  };

  factory SavedProject.fromJson(
    String id,
    Map<String, dynamic> json,
    DateTime updatedAt,
  ) {
    final result = Map<String, dynamic>.from(json['result'] as Map);
    List<String> texts(String key) => (result[key] as List).cast<String>();
    final ext = json['imageExtension'] as String?;
    if (ext != null && !['jpg', 'png', 'webp', 'gif'].contains(ext)) {
      throw const FormatException('Invalid saved image type.');
    }
    return SavedProject(
      id: id,
      title: json['title'] as String,
      type: json['type'] as String,
      favorite: json['favorite'] == true,
      imageExtension: ext,
      updatedAt: updatedAt,
      input: Map<String, dynamic>.from(json['input'] as Map? ?? {}),
      result: DesignResult(
        conceptAvailable: result['conceptAvailable'] == true,
        fallbackConcept: result['fallbackConcept'] == true,
        brief: result['brief'] as String,
        direction: result['direction'] as String,
        mood: result['mood'] as String,
        summary: result['summary'] as String,
        prompt: result['prompt'] as String,
        negativePrompt: result['negativePrompt'] as String,
        palette: [
          for (final pair in result['palette'] as List)
            ((pair as List)[0] as String, pair[1] as String),
        ],
        materials: texts('materials'),
        furniture: texts('furniture'),
        lighting: texts('lighting'),
        layout: texts('layout'),
        implementation: texts('implementation'),
        status: DesignImageStatus.values.byName(result['status'] as String),
      ),
    );
  }

  DesignResult withImage(ImagePayload? image) => DesignResult(
    conceptAvailable: result.conceptAvailable,
    fallbackConcept: result.fallbackConcept,
    brief: result.brief,
    direction: result.direction,
    mood: result.mood,
    palette: result.palette,
    materials: result.materials,
    furniture: result.furniture,
    lighting: result.lighting,
    layout: result.layout,
    implementation: result.implementation,
    summary: result.summary,
    prompt: result.prompt,
    negativePrompt: result.negativePrompt,
    status: image == null && result.status == DesignImageStatus.ready
        ? DesignImageStatus.unavailable
        : result.status,
    image: image,
  );
}
