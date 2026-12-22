import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:roeya/core/localization/app_localizations.dart';
import 'package:roeya/features/design/data/models/design_response.dart';
import 'package:roeya/features/design/domain/entities/design_result.dart';

void main() {
  test('quota failure preserves the returned design concept', () {
    final result = DesignResponse.parse({
      'concept_generation_ok': true,
      'image_generation_ok': false,
      'image_error_code': 'CF_QUOTA_ERROR',
      'design_brief': 'A calm, warm living room.',
    });

    expect(result.status, DesignImageStatus.quota);
    expect(result.conceptAvailable, isTrue);
    expect(result.brief, 'A calm, warm living room.');
  });

  test('daily quota recovery guidance is localized', () async {
    final english = await AppLocalizations.delegate.load(const Locale('en'));
    final arabic = await AppLocalizations.delegate.load(const Locale('ar'));

    expect(english.renderQuota, contains('daily quota'));
    expect(english.renderQuota, contains('after the quota resets'));
    expect(arabic.renderQuota, contains('الحد اليومي'));
    expect(arabic.renderQuota, contains('بعد تجدد الحصة'));
  });
}
