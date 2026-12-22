import 'package:roeya/core/utils/request_cancellation.dart';
import 'package:roeya/core/widgets/studio_select.dart';
import 'package:roeya/core/localization/app_localization_delegates.dart';

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roeya/core/localization/app_localizations.dart';
import 'package:roeya/core/services/android_media_service.dart';
import 'package:roeya/core/theme/app_theme.dart';
import 'package:roeya/features/design/data/models/design_response.dart';
import 'package:roeya/features/design/data/repos/design_repo.dart';
import 'package:roeya/features/design/domain/entities/design_input.dart';
import 'package:roeya/features/design/domain/entities/design_result.dart';
import 'package:roeya/features/design/presentation/manager/design_cubit.dart';
import 'package:roeya/features/design/presentation/views/design_view.dart';
import 'package:roeya/features/projects/presentation/manager/projects_cubit.dart';
import 'package:roeya/features/projects/domain/entities/saved_project.dart';

import '../../support/empty_project_repository.dart';

import 'package:roeya/features/design/presentation/widgets/design_fields.dart';
import 'package:roeya/features/design/presentation/widgets/original_design_options.dart';

class _Repository implements DesignRepository {
  DesignInput? request;
  @override
  Future<DesignResult> generate(
    DesignInput input,
    RequestCancellation token,
  ) async {
    request = input;
    return DesignResponse.parse({
      'concept_generation_ok': true,
      'image_generation_ok': false,
      'design_brief': 'Test concept',
      'image_error_code': 'CF_NOT_CONFIGURED',
      'concept_summary': 'Test summary',
      'image_generation_prompt': 'Test prompt',
      'materials': [
        {'material': 'Wood', 'usage': 'Floor'},
      ],
    });
  }
}

class _Media extends AndroidMediaService {
  @override
  Future<Uint8List?> pickImage() async =>
      File('ROEYA-ui/src/assets/living.jpg').readAsBytesSync();
}

void main() {
  test(
    'saved designs never regenerate after losing required image conditioning',
    () async {
      final repository = _Repository();
      final cubit = DesignCubit(repository, _Media());
      addTearDown(cubit.close);
      const result = DesignResult(
        conceptAvailable: true,
        fallbackConcept: false,
        brief: 'Saved concept',
        direction: '',
        mood: '',
        palette: [],
        materials: [],
        furniture: [],
        lighting: [],
        layout: [],
        status: DesignImageStatus.unavailable,
      );
      final project = SavedProject(
        id: 'saved',
        title: 'Saved',
        type: 'residential',
        result: result,
        input: {
          'imageExtensions': {'reference': 'png'},
          'fields': {'space': 'Bedroom'},
        },
        updatedAt: DateTime.utc(2026),
      );
      cubit.openSaved(project, null);
      await cubit.generate();
      expect(repository.request, isNull);
      expect(cubit.state.feedback, DesignFeedback.missingReferences);
      expect(cubit.state.result!.brief, 'Saved concept');
    },
  );
  TestWidgetsFlutterBinding.ensureInitialized();
  test('legacy saved style remains a custom direction', () {
    final input = DesignInput(
      type: ProjectType.residential,
      style: 'Japandi',
      fields: {DesignField.space: 'Bedroom'},
      palette: [],
      images: {},
    );
    expect(input.toJson()['custom_style'], 'Japandi');
    expect(input.toJson().containsKey('interior_style'), isFalse);
  });
  for (final type in ProjectType.values) {
    test(
      'generates ${type.name} with optional images and original constraints',
      () async {
        final repository = _Repository();
        final cubit = DesignCubit(repository, _Media());
        addTearDown(cubit.close);
        cubit.selectType(type);
        cubit.next();
        cubit.skipImages();
        cubit.selectStyle('Modern');
        cubit.next();
        cubit.change(
          DesignField.space,
          type == ProjectType.commercial ? 'Cafe' : 'Bedroom',
        );
        cubit.change(DesignField.materials, 'Wood, Glass');
        cubit.change(DesignField.lightPurpose, 'Ambient');
        cubit.change(DesignField.lightFixtures, 'Floor Lamp, Pendant');
        cubit.change(DesignField.dimensions, '5m x 4m');
        cubit.change(DesignField.requirements, 'Keep the window clear');
        cubit.change(DesignField.preferences, 'Easy to clean');
        cubit.palette(['#FFFFFF']);
        await cubit.generate(language: 'ar');
        final json = repository.request!.toJson();
        expect(json['project_type'], type.name);
        expect(json['language'], 'ar');
        expect(json['interior_style'], 'Modern');
        expect(json.containsKey('uploads'), isFalse);
        expect(
          json[type == ProjectType.commercial ? 'business_type' : 'space_type'],
          type == ProjectType.commercial ? 'Cafe' : 'Bedroom',
        );
        expect(json['preferred_colors'], ['#FFFFFF']);
        expect(json['materials'], ['Wood', 'Glass']);
        expect(json['lighting'], {
          'purpose': 'Ambient',
          'fixtures': ['Floor Lamp', 'Pendant'],
        });
        expect(json['additional_prefs'], contains('Keep the window clear'));
        expect(json['additional_prefs'], contains('Easy to clean'));
        expect(cubit.state.result!.materials.single, 'Wood · Floor');
        expect(cubit.state.result!.prompt, 'Test prompt');
        expect(cubit.state.result!.summary, 'Test summary');
        cubit.back();
        expect(cubit.state.input.text(DesignField.dimensions), '5m x 4m');
        expect(cubit.state.input.palette, ['#FFFFFF']);
      },
    );
  }

  test(
    'reference skips style and uploads/drafts survive project switching',
    () async {
      final cubit = DesignCubit(_Repository(), _Media());
      addTearDown(cubit.close);
      cubit.selectType(ProjectType.commercial);
      cubit.change(DesignField.space, 'Cafe');
      await cubit.pick(DesignImageRole.logo);
      await cubit.pick(DesignImageRole.reference);
      cubit.next();
      cubit.next();
      expect(cubit.state.step, DesignStep.details);
      cubit.back();
      expect(cubit.state.step, DesignStep.images);
      cubit.selectType(ProjectType.residential);
      cubit.change(DesignField.space, 'Bedroom');
      expect(
        cubit.state.input.images.containsKey(DesignImageRole.logo),
        isFalse,
      );
      cubit.selectType(ProjectType.commercial);
      expect(cubit.state.input.text(DesignField.space), 'Cafe');
      expect(
        cubit.state.input.images.keys,
        containsAll([DesignImageRole.logo, DesignImageRole.reference]),
      );
    },
  );

  for (final language in ['en', 'ar']) {
    for (final type in ProjectType.values) {
      testWidgets(
        'original options and result remain available: ${type.name} $language',
        (tester) async {
          final cubit = DesignCubit(_Repository(), _Media());
          addTearDown(cubit.close);
          cubit.selectType(type);
          cubit.next();
          cubit.skipImages();
          cubit.skipStyle();
          cubit.change(
            DesignField.space,
            type == ProjectType.commercial ? 'Cafe' : 'Bedroom',
          );
          await tester.runAsync(
            () => rootBundle.loadString('assets/parity/design_forms.json'),
          );
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.forLocale(
                Brightness.light,
                arabic: language == 'ar',
              ),
              locale: Locale(language),
              localizationsDelegates: appLocalizationDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: MultiBlocProvider(
                  providers: [
                    BlocProvider.value(value: cubit),
                    BlocProvider(
                      create: (_) => ProjectsCubit(EmptyProjectRepository()),
                    ),
                  ],
                  child: const DesignView(),
                ),
              ),
            ),
          );
          final formFuture = tester
              .widget<FutureBuilder<Map<String, dynamic>>>(
                find.descendant(
                  of: find.byType(OriginalDesignOptions),
                  matching: find.byType(FutureBuilder<Map<String, dynamic>>),
                ),
              )
              .future!;
          await tester.runAsync(() => formFuture);
          await tester.pumpAndSettle();
          expect(find.byType(OriginalDesignOptions), findsOneWidget);
          final options = find.descendant(
            of: find.byType(OriginalDesignOptions),
            matching: find.byType(StudioSelect<String>),
          );
          await tester.ensureVisible(options.first);
          await tester.pumpAndSettle();
          expect(find.byType(FilterChip), findsWidgets);
          expect(
            find.text('Additional options could not be loaded.'),
            findsNothing,
          );
          if (language == 'en' && type == ProjectType.residential) {
            final space = options.first;
            await tester.ensureVisible(space);
            await tester.tap(space);
            await tester.pumpAndSettle();
            await tester.tap(find.text("Living Room").last);
            await tester.pumpAndSettle();
            expect(cubit.state.input.text(DesignField.space), 'Living Room');
            for (final (field, key) in [
              (DesignField.budget, 'budget'),
              (DesignField.users, 'number_of_users'),
              (DesignField.ceilingHeight, 'ceiling_height'),
            ]) {
              final selector = find.byKey(
                ValueKey<(ProjectType?, DesignField)>((type, field)),
              );
              final dropdown = find.descendant(
                of: selector,
                matching: find.byType(StudioSelect<String>),
              );
              final widget = tester.widget<StudioSelect<String>>(dropdown);
              for (final item in widget.options) {
                final value = item.value;
                if (value == 'custom' || value.isEmpty) continue;
                await tester.ensureVisible(dropdown);
                await tester.tap(dropdown);
                await tester.pumpAndSettle();
                await tester.scrollUntilVisible(
                  find.text(value),
                  120,
                  scrollable: find
                      .descendant(
                        of: find.byType(ListView).last,
                        matching: find.byType(Scrollable),
                      )
                      .first,
                );
                await tester.tap(find.text(value).last);
                await tester.pumpAndSettle();
                await tester.pump();
                expect(
                  cubit.state.input.toJson()[key],
                  field == DesignField.budget ? double.parse(value) : value,
                );
              }
            }
            final warm = find.widgetWithText(FilterChip, 'Warm Neutral');
            await tester.ensureVisible(warm);
            await tester.pumpAndSettle();
            await tester.tap(warm);
            await tester.pumpAndSettle();
            expect(cubit.state.input.palette.first, '#E7D7C9');
            expect(tester.widget<FilterChip>(warm).selected, isTrue);
            await tester.tap(warm);
            await tester.pumpAndSettle();
            expect(cubit.state.input.palette, isEmpty);
            final field = find.descendant(
              of: find.byType(DesignFields),
              matching: find.byKey(
                ValueKey<(DesignStep, ProjectType?, DesignField)>((
                  DesignStep.details,
                  type,
                  DesignField.space,
                )),
              ),
            );
            expect(field, findsNothing);
          }
          await cubit.generate();
          await tester.pumpAndSettle();
          expect(find.text('Test concept'), findsOneWidget);
          expect(find.text('Test summary'), findsOneWidget);
          expect(find.text('Wood · Floor'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        },
      );
    }
  }
}
