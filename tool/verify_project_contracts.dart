import 'dart:io';
// Dependency-free checks of the actual durable project codec.
import 'dart:convert';

import 'package:roeya/features/projects/domain/entities/saved_project.dart';
import 'package:roeya/features/design/domain/entities/design_result.dart';

void main() {
  const result = DesignResult(
    conceptAvailable: true,
    fallbackConcept: true,
    brief: 'غرفة المعيشة',
    direction: 'Modern',
    mood: 'Calm',
    palette: [('أزرق', '#123456')],
    materials: ['Wood'],
    furniture: ['Chair'],
    lighting: ['Warm'],
    layout: ['Open'],
    status: DesignImageStatus.unavailable,
    prompt: 'Original concept prompt',
    implementation: ['Measure first'],
  );
  final original = SavedProject(
    id: '00123456',
    title: 'مشروعي',
    type: 'residential',
    result: result,
    input: {
      'language': 'ar',
      'fields': {'name': 'مشروعي'},
    },
    updatedAt: DateTime.utc(2026, 12, 11),
    favorite: true,
  );
  final json =
      jsonDecode(jsonEncode(original.toJson())) as Map<String, dynamic>;
  final restored = SavedProject.fromJson(original.id, json, original.updatedAt);
  if (restored.id != '00123456' ||
      restored.title != original.title ||
      !restored.favorite ||
      restored.result.palette.single != result.palette.single ||
      restored.result.prompt != result.prompt ||
      restored.result.brief != result.brief ||
      !restored.result.fallbackConcept ||
      restored.withImage(null).image != null) {
    throw StateError('Saved project round-trip failed.');
  }
  try {
    SavedProject.fromJson(original.id, {
      ...json,
      'imageExtension': '../secret',
    }, original.updatedAt);
    throw StateError('Invalid image path accepted.');
  } on FormatException {
    /* Correct rejection. */
  }
  stdout.writeln(
    'Saved-project codec passed: original string IDs, Arabic, palette, concept provenance, favorites, partial image state and unsafe extension rejection.',
  );
}
