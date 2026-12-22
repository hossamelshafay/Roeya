import 'package:roeya/core/utils/request_cancellation.dart';

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roeya/core/localization/app_localization_delegates.dart';
import 'package:roeya/core/localization/app_localizations.dart';
import 'package:roeya/core/services/android_media_service.dart';
import 'package:roeya/core/theme/app_theme.dart';
import 'package:roeya/core/utils/image_payload.dart';
import 'package:roeya/features/design/data/repos/design_repo.dart';
import 'package:roeya/features/design/domain/entities/design_input.dart';
import 'package:roeya/features/design/domain/entities/design_result.dart';
import 'package:roeya/features/design/presentation/manager/design_cubit.dart';
import 'package:roeya/features/design/presentation/views/design_view.dart';
import 'package:roeya/features/design/presentation/widgets/design_generation_experience.dart';
import 'package:roeya/features/design/presentation/widgets/design_image_reveal.dart';

class _PendingRepository implements DesignRepository {
  int calls = 0;
  final pending = Completer<DesignResult>();

  @override
  Future<DesignResult> generate(DesignInput input, RequestCancellation token) {
    calls++;
    return pending.future;
  }
}

class _RetryRepository implements DesignRepository {
  int calls = 0;

  @override
  Future<DesignResult> generate(
    DesignInput input,
    RequestCancellation token,
  ) async {
    calls++;
    if (calls == 1) {
      throw DioException(
        requestOptions: RequestOptions(path: '/design/generate'),
        type: DioExceptionType.receiveTimeout,
      );
    }
    return const DesignResult(
      conceptAvailable: true,
      fallbackConcept: false,
      brief: 'Recovered design',
      direction: '',
      mood: '',
      palette: [],
      materials: [],
      furniture: [],
      lighting: [],
      layout: [],
      status: DesignImageStatus.unavailable,
    );
  }
}

class _Media extends AndroidMediaService {
  @override
  Future<Uint8List?> pickImage() async => _imageBytes();
}

Uint8List _imageBytes() =>
    File('ROEYA-ui/src/assets/living.jpg').readAsBytesSync();

DesignCubit _readyCubit(DesignRepository repository) {
  final cubit = DesignCubit(repository, _Media());
  cubit.selectType(ProjectType.residential);
  cubit.next();
  cubit.skipImages();
  cubit.skipStyle();
  cubit.change(DesignField.space, 'Bedroom');
  return cubit;
}

Widget _app(DesignCubit cubit, {String language = 'en'}) => MaterialApp(
  theme: AppTheme.forLocale(Brightness.light, arabic: language == 'ar'),
  locale: Locale(language),
  localizationsDelegates: appLocalizationDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: BlocProvider.value(value: cubit, child: const DesignView()),
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('preferences-only generation shows a blueprint and selections', (
    tester,
  ) async {
    final repository = _PendingRepository();
    final cubit = _readyCubit(repository)
      ..selectStyle('Japandi')
      ..palette(['#E7D7C9']);
    addTearDown(cubit.close);

    await tester.pumpWidget(_app(cubit));
    unawaited(cubit.generate(language: 'en'));
    await tester.pump();

    expect(find.byType(DesignGenerationExperience), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(DesignGenerationExperience),
        matching: find.byType(CustomPaint),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Bedroom'), findsOneWidget);
    expect(find.textContaining('Japandi'), findsOneWidget);
    expect(find.text('Creating your design'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    cubit.cancel();
  });

  testWidgets('uploaded room image is retained under the scanning overlay', (
    tester,
  ) async {
    final repository = _PendingRepository();
    final cubit = _readyCubit(repository);
    await cubit.pick(DesignImageRole.space);
    addTearDown(cubit.close);

    await tester.pumpWidget(_app(cubit, language: 'ar'));
    unawaited(cubit.generate(language: 'ar'));
    await tester.pump();

    final image = tester.widget<Image>(find.byType(Image).first);
    expect(image.fit, BoxFit.cover);
    expect(image.image, isA<MemoryImage>());
    expect((image.image as MemoryImage).bytes, orderedEquals(_imageBytes()));
    expect(find.text('جارٍ إنشاء تصميمك'), findsOneWidget);
    expect(find.text('Bedroom'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    cubit.cancel();
  });

  testWidgets('missing optional preferences do not break blueprint loading', (
    tester,
  ) async {
    final repository = _PendingRepository();
    final cubit = _readyCubit(repository);
    addTearDown(cubit.close);

    await tester.pumpWidget(_app(cubit));
    unawaited(cubit.generate(language: 'en'));
    await tester.pump();

    expect(find.byType(DesignGenerationExperience), findsOneWidget);
    expect(find.textContaining('Bedroom'), findsOneWidget);
    expect(find.textContaining('Design style'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    cubit.cancel();
  });

  testWidgets('decoded result image reveals over the architectural blueprint', (
    tester,
  ) async {
    final payload = ImagePayload(_imageBytes());
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: appLocalizationDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              child: DesignImageReveal(
                image: payload,
                semanticLabel: 'Generated design',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.fit, BoxFit.cover);
    final preview = tester.getSize(find.byType(DesignImageReveal));
    expect(preview.width / preview.height, closeTo(4 / 3, .01));
    final context = tester.element(find.byType(DesignImageReveal));
    await tester.runAsync(
      () => precacheImage(MemoryImage(payload.bytes), context),
    );
    await tester.pump();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  for (final (label, file) in [
    ('portrait', 'ROEYA-ui/src/assets/bedroom.jpg'),
    ('landscape', 'assets/logo.png'),
    ('square', 'ROEYA-ui/src/assets/chair.jpg'),
  ]) {
    testWidgets('result preview fills the card for $label images', (
      tester,
    ) async {
      final bytes = File(file).readAsBytesSync();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: appLocalizationDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                child: DesignImageReveal(
                  image: ImagePayload(bytes),
                  semanticLabel: 'Generated design',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final image = tester.widget<Image>(find.byType(Image));
      final preview = tester.getSize(find.byType(DesignImageReveal));
      expect(image.fit, BoxFit.cover);
      expect(preview.width / preview.height, closeTo(4 / 3, .01));
      expect(
        tester
            .widget<ClipRRect>(
              find.descendant(
                of: find.byType(DesignImageReveal),
                matching: find.byType(ClipRRect),
              ),
            )
            .borderRadius,
        BorderRadius.circular(StudioSpace.heroRadius),
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }

  test(
    'duplicate generation requests are ignored and cancellation is honored',
    () async {
      final repository = _PendingRepository();
      final cubit = _readyCubit(repository);
      addTearDown(cubit.close);

      final first = cubit.generate();
      final second = cubit.generate();
      expect(repository.calls, 1);
      expect(cubit.state.generating, isTrue);

      cubit.cancel();
      repository.pending.complete(
        const DesignResult(
          conceptAvailable: false,
          fallbackConcept: false,
          brief: '',
          direction: '',
          mood: '',
          palette: [],
          materials: [],
          furniture: [],
          lighting: [],
          layout: [],
          status: DesignImageStatus.unavailable,
        ),
      );
      await Future.wait([first, second]);
      expect(cubit.state.generating, isFalse);
      expect(cubit.state.feedback, DesignFeedback.cancelled);
      expect(repository.calls, 1);
    },
  );

  test('timeout is surfaced and generation can be retried', () async {
    final repository = _RetryRepository();
    final cubit = _readyCubit(repository);
    addTearDown(cubit.close);

    await cubit.generate();
    expect(cubit.state.failure, isNotNull);
    expect(cubit.state.generating, isFalse);

    await cubit.generate();
    expect(repository.calls, 2);
    expect(cubit.state.failure, isNull);
    expect(cubit.state.result?.brief, 'Recovered design');
  });
}
