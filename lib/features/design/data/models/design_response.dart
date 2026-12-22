import '../../../../core/utils/image_payload.dart';
import '../../domain/entities/design_result.dart';

String _text(Object? value) => value is String ? value.trim() : '';

List<String> _items(Object? value) {
  if (value is String && value.trim().isNotEmpty) return [value.trim()];
  if (value is! List<dynamic>) return const [];
  return value
      .map((item) {
        if (item is! Map<String, dynamic>) return _text(item);
        return item.values
            .map(_text)
            .where((value) => value.isNotEmpty)
            .join(' · ');
      })
      .where((value) => value.isNotEmpty)
      .toList(growable: false);
}

abstract final class DesignResponse {
  static DesignResult parse(Map<String, dynamic> data) {
    final concept = data['concept_generation_ok'];
    final rendered = data['image_generation_ok'];
    if (concept is! bool || rendered is! bool) {
      throw const FormatException('Invalid design response.');
    }
    final brief = _text(data['design_brief']);
    final encoded = _text(data['image_base64']);
    final mime = _text(data['image_mime_type']);
    ImagePayload? image;
    if (rendered &&
        data['image_generation_status'] == 'success' &&
        encoded.isNotEmpty) {
      try {
        image = ImagePayload.fromServer(encoded, mime.isEmpty ? null : mime);
      } on FormatException {
        // Preserve the real concept even when a render cannot be decoded.
      }
    }
    final errorCode = _text(data['image_error_code'] ?? data['error_type']);
    final status = image != null
        ? DesignImageStatus.ready
        : switch (errorCode) {
            'CF_NOT_CONFIGURED' ||
            'cf_not_configured' => DesignImageStatus.unavailable,
            'CF_AUTH_ERROR' || 'cf_auth_error' => DesignImageStatus.denied,
            'CF_QUOTA_ERROR' || 'cf_quota_error' => DesignImageStatus.quota,
            'CF_INVALID_REQUEST' ||
            'cf_invalid_request' ||
            'CF_UNSUPPORTED_IMAGE' => DesignImageStatus.invalid,
            _ => DesignImageStatus.failed,
          };
    final colors = data['color_palette'];
    return DesignResult(
      conceptAvailable: concept,
      fallbackConcept: data['concept_generation_status'] == 'fallback_used',
      brief: brief.isEmpty ? _text(data['concept_summary']) : brief,
      direction: _text(data['style_direction']),
      mood: _text(data['mood']),
      palette: colors is List
          ? [
              for (final color in colors.whereType<Map<String, dynamic>>())
                if (RegExp(r'^#[a-fA-F0-9]{6}$').hasMatch(_text(color['hex'])))
                  (_text(color['name']), _text(color['hex'])),
            ]
          : const [],
      materials: _items(data['materials']),
      furniture: _items(data['furniture_suggestions']),
      lighting: _items(data['lighting_suggestions']),
      layout: _items(data['layout_suggestions']),
      status: status,
      image: image,
      summary: _text(data['concept_summary']),
      prompt: _text(data['image_generation_prompt']),
      negativePrompt: _text(data['negative_prompt']),
      implementation: _items(data['implementation_tips']),
    );
  }
}
