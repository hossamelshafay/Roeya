// Dependency-free checks of production request mapping and response parsing.
// Run: dart tool/verify_ai_contracts.dart
import 'dart:io';

import 'package:roeya/features/furniture/domain/entities/furniture_request.dart';
import 'package:roeya/features/furniture/data/models/furniture_response.dart';
import 'package:roeya/features/design/domain/entities/design_input.dart';
import 'package:roeya/features/design/data/models/design_response.dart';
import 'package:roeya/features/design/domain/entities/design_result.dart';
import 'package:roeya/core/utils/image_payload.dart';

void check(bool condition, String message) {
  if (!condition) throw StateError(message);
}

void rejects(void Function() action) {
  try {
    action();
  } on FormatException {
    return;
  }
  throw StateError('Invalid input was accepted.');
}

void main() {
  for (final category in FurnitureFields.categoryIds) {
    final json = FurnitureRequest(
      category,
      {'n_seats': 2},
      {'width': '254', 'depth': '٢٥٫٤'},
      hasStorage: true,
    ).toJson();
    check(json['width'] == 100 && json['depth'] == 10, 'cm conversion');
    check(
      json['category'] == category && json['n_seats'] == 2,
      'canonical values',
    );
    check(!json.containsKey('height'), 'unknown dimension must be omitted');
  }
  for (final value in ['0', '-1', 'NaN', 'Infinity', 'bad']) {
    rejects(
      () => FurnitureRequest('sofas_armchairs', {}, {
        'width': value,
      }, hasStorage: false).toJson(),
    );
  }
  rejects(() => FurnitureRequest('sofas', {}, {}, hasStorage: false).toJson());
  rejects(
    () => FurnitureRequest(
      'sofas_armchairs',
      {'n_seats': 1.5},
      {},
      hasStorage: false,
    ).toJson(),
  );
  final image = ImagePayload(
    File('ROEYA-ui/src/assets/living.jpg').readAsBytesSync(),
  );
  for (final type in ProjectType.values) {
    final input = DesignInput(
      type: type,
      style: 'Modern',
      fields: {
        DesignField.name: 'Contract verification',
        DesignField.space: 'User selected space',
        DesignField.area: '25',
        DesignField.colors: 'blue,green',
      },
      palette: ['#FFFFFF'],
      images: {DesignImageRole.space: image},
    );
    final json = input.toJson();
    check(json['project_type'] == type.name, 'project mapping');
    check(
      json.containsKey(
        type == ProjectType.commercial ? 'business_type' : 'space_type',
      ),
      'space mapping',
    );
    check(
      (json['uploads'] as Map)['spacePhoto'] == image.toDataUri(),
      'upload role',
    );
    check((json['preferred_colors'] as List).length == 3, 'palette mapping');
  }
  rejects(
    () => DesignInput(
      type: null,
      style: null,
      fields: {},
      palette: [],
      images: {},
    ).toJson(),
  );
  rejects(() => ImagePayload.fromServer('not-base64', 'image/png'));
  final estimate = FurnitureResponse.estimate({
    'predicted_price_egp': 123.45,
    'currency': 'EGP',
    'price_note': 'Parser fixture only',
  });
  check(
    estimate.price == 123.45 && estimate.currency == 'EGP',
    'no double currency conversion',
  );
  rejects(
    () => FurnitureResponse.estimate({
      'predicted_price_egp': double.nan,
      'currency': 'EGP',
    }),
  );
  final partial = DesignResponse.parse({
    'concept_generation_ok': true,
    'image_generation_ok': false,
    'error_type': 'CF_NOT_CONFIGURED',
    'concept_generation_status': 'fallback_used',
    'design_brief': 'Parser fixture only',
  });
  check(
    partial.status == DesignImageStatus.unavailable &&
        partial.fallbackConcept &&
        partial.image == null,
    'partial response semantics',
  );
  rejects(() => DesignResponse.parse({'success': true}));
  stdout.writeln(
    'AI contract checks passed: 12 categories, unit conversion, invalid input, '
    '4 project types, original photo upload, currency and partial provider responses. '
    'These are contract tests, not live predictions.',
  );
}
