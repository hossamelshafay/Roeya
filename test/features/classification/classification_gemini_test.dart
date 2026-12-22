import 'package:roeya/features/classification/data/models/style_prediction_response.dart';
import 'package:roeya/core/utils/request_cancellation.dart';

import 'dart:convert';
import 'dart:typed_data';

import 'package:roeya/core/errors/failures.dart';
import 'package:roeya/features/classification/domain/entities/classification_failure.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roeya/core/localization/app_localization_delegates.dart';
import 'package:roeya/core/localization/app_localizations.dart';
import 'package:roeya/core/services/android_media_service.dart';
import 'package:roeya/core/utils/image_payload.dart';
import 'package:roeya/features/classification/domain/entities/style_prediction.dart';
import 'package:roeya/features/classification/data/repos/classification_repo.dart';
import 'package:roeya/features/classification/presentation/manager/classification_cubit.dart';
import 'package:roeya/features/classification/presentation/views/classification_view.dart';
import 'package:roeya/features/classification/presentation/widgets/classifier_style_label.dart';

Map<String, dynamic> fixture() => {
  'provider': 'gemini',
  'model': 'configured-model',
  'style': 'Modern',
  'status': 'classified',
  'is_interior': true,
  'is_uncertain': false,
  'summary': 'Clean lines.',
  'summary_ar': 'خطوط واضحة.',
  'alternatives': ['Contemporary'],
};

class _Media extends AndroidMediaService {
  @override
  Future<Uint8List?> pickImage() async => base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+a0JcAAAAASUVORK5CYII=',
  );
}

class _Repository implements ClassificationRepository {
  Object? error;
  StylePrediction result = StylePredictionResponse.parse(fixture());
  @override
  Future<StylePrediction> classify(
    ImagePayload image,
    RequestCancellation token,
  ) async {
    if (error case final error?) throw error;
    return result;
  }
}

void main() {
  test('only the eight original supported labels parse', () {
    expect(InteriorStyle.values.map((s) => s.apiLabel), [
      'Traditional',
      'Transitional',
      'Scandinavian',
      'Modern',
      'Industrial',
      'Coastal',
      'Contemporary',
      'Mediterranean',
    ]);
    for (final style in InteriorStyle.values) {
      final prediction = StylePredictionResponse.parse({
        ...fixture(),
        'style': style.apiLabel,
        'alternatives': [],
      });
      expect(prediction.style, style);
    }
    for (final change in [
      {'style': 'Japandi'},
      {'style': 'modern'},
      {'confidence': 0.99},
      {'is_uncertain': 'false'},
      {'summary_ar': ''},
      {
        'alternatives': ['Modern'],
      },
      {
        'alternatives': ['Coastal', 'Coastal'],
      },
      {'is_interior': false},
      {'style': null},
      {'status': 'unsupported'},
    ]) {
      expect(
        () => StylePredictionResponse.parse({...fixture(), ...change}),
        throwsFormatException,
      );
    }
  });

  test('unsupported interiors have no invented label or alternatives', () {
    final result = StylePredictionResponse.parse({
      ...fixture(),
      'style': null,
      'status': 'unsupported',
      'is_uncertain': true,
      'alternatives': [],
    });
    expect(result.style, isNull);
    expect(result.uncertain, isTrue);
  });

  for (final language in ['en', 'ar']) {
    testWidgets(
      'renders real response contract without confidence scores in $language',
      (tester) async {
        final repository = _Repository();
        final cubit = ClassificationCubit(repository, _Media());
        addTearDown(cubit.close);
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(language),
            localizationsDelegates: appLocalizationDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: BlocProvider.value(
              value: cubit,
              child: const Scaffold(body: ClassificationView()),
            ),
          ),
        );
        await cubit.pick();
        await cubit.classify();
        await tester.pumpAndSettle();
        final strings = AppLocalizations.of(
          tester.element(find.byType(ClassificationView)),
        );
        for (final style in InteriorStyle.values) {
          expect(classifierStyleLabel(strings, style), isNotEmpty);
        }
        expect(
          find.text(language == 'ar' ? 'خطوط واضحة.' : 'Clean lines.'),
          findsOneWidget,
        );
        expect(find.textContaining('%'), findsNothing);
        expect(find.textContaining('Model confidence'), findsNothing);
        expect(
          find.text(classifierStyleLabel(strings, InteriorStyle.coastal)),
          findsNothing,
        );
        for (final code in [
          'STYLE_ANALYSIS_TIMEOUT',
          'STYLE_ANALYSIS_QUOTA',
          'STYLE_ANALYSIS_UNAVAILABLE',
          'STYLE_ANALYSIS_INVALID_RESPONSE',
          'INVALID_IMAGE',
        ]) {
          repository.error = ClassificationFailure(
            const Failure.server(message: 'Test failure', statusCode: 503),
            code: code,
          );
          await cubit.classify();
          await tester.pumpAndSettle();
          expect(cubit.state.analysisError, code);
          final message = switch (code) {
            'STYLE_ANALYSIS_TIMEOUT' => strings.classificationTimeout,
            'STYLE_ANALYSIS_QUOTA' => strings.classificationQuota,
            'STYLE_ANALYSIS_UNAVAILABLE' => strings.classifierUnavailable,
            'INVALID_IMAGE' => strings.classificationInvalidImage,
            _ => strings.classificationFailed,
          };
          expect(find.text(message), findsOneWidget);
        }
        repository.error = null;
        repository.result = StylePredictionResponse.parse({
          ...fixture(),
          'style': null,
          'status': 'unsupported',
          'is_uncertain': true,
          'alternatives': [],
        });
        await cubit.classify();
        await tester.pumpAndSettle();
        expect(find.text(strings.classificationUnsupported), findsOneWidget);
      },
    );
  }
}
