import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roeya/core/localization/app_localization_delegates.dart';
import 'package:roeya/core/localization/app_localizations.dart';
import 'package:roeya/core/theme/app_theme.dart';
import 'package:roeya/core/widgets/studio_select.dart';
import 'package:roeya/core/constants/app_constants.dart';
import 'package:roeya/features/home/presentation/widgets/studio_navigation.dart';
import 'package:roeya/core/routing/app_routes.dart';
import 'package:roeya/features/design/domain/entities/design_input.dart';
import 'package:roeya/features/design/presentation/widgets/design_preference_choice.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const capture = bool.fromEnvironment('ROEYA_CAPTURE_UI');
  setUpAll(() async {
    if (!capture) return;
    for (final entry in {
      'sans-serif': 'C:/Windows/Fonts/segoeui.ttf',
      'serif': 'C:/Windows/Fonts/georgia.ttf',
      'MaterialIcons': 'build/unit_test_assets/fonts/MaterialIcons-Regular.otf',
    }.entries) {
      await (FontLoader(entry.key)..addFont(
            File(entry.value).readAsBytes().then(ByteData.sublistView),
          ))
          .load();
    }
  });
  Future<void> snapshot(WidgetTester tester, String name) async {
    if (!capture) return;
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('capture')),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('reports/selections/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
    });
  }

  for (final ar in [false, true]) {
    for (final dark in [false, true]) {
      testWidgets(
        'modern selectors preserve canonical values ar=$ar dark=$dark',
        (tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          var fields = <DesignField, String>{
            DesignField.space: 'Bedroom',
            DesignField.name: 'My room',
          };
          final spaceLabel = ar ? 'نوع المساحة' : 'Space type';
          final moods = [
            ('Calm', ar ? 'هادئ' : 'Calm'),
            ('Warm', ar ? 'دافئ' : 'Warm'),
          ];
          await tester.pumpWidget(
            RepaintBoundary(
              key: const ValueKey('capture'),
              child: MaterialApp(
                theme: AppTheme.forLocale(
                  dark ? Brightness.dark : Brightness.light,
                  arabic: ar,
                ),
                locale: Locale(ar ? 'ar' : 'en'),
                localizationsDelegates: appLocalizationDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: StatefulBuilder(
                  builder: (context, setState) {
                    final input = DesignInput(
                      type: ProjectType.residential,
                      style: 'Modern',
                      fields: fields,
                      palette: const [],
                      images: const {},
                    );
                    return StudioNavigation(
                      location: AppRoutes.home,
                      child: ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          Text(
                            ar ? 'تفاصيل المشروع' : 'Project details',
                            style: Theme.of(context).textTheme.headlineLarge,
                          ),
                          const SizedBox(height: 20),
                          DesignPreferenceChoice(
                            input: input,
                            field: DesignField.space,
                            title: spaceLabel,
                            values: [
                              {
                                'value': 'Bedroom',
                                'text': ar ? 'غرفة نوم' : 'Bedroom',
                              },
                              {
                                'value': 'Living Room',
                                'text': ar ? 'غرفة معيشة' : 'Living Room',
                              },
                            ],
                            multiple: false,
                            label: (item) => item['text'].toString(),
                            onChange: (field, value) => setState(
                              () => fields = {...fields, field: value},
                            ),
                          ),
                          DesignPreferenceChoice(
                            input: input,
                            field: DesignField.mood,
                            title: ar ? 'الأجواء' : 'Mood',
                            values: [
                              for (final m in moods)
                                {'value': m.$1, 'text': m.$2},
                            ],
                            multiple: false,
                            label: (item) => item['text'].toString(),
                            onChange: (field, value) => setState(
                              () => fields = {...fields, field: value},
                            ),
                          ),
                          DesignPreferenceChoice(
                            input: input,
                            field: DesignField.avoidColors,
                            title: ar ? 'ألوان يجب تجنبها' : 'Colors to avoid',
                            values: [
                              {'value': 'Red', 'text': ar ? 'أحمر' : 'Red'},
                              {'value': 'Black', 'text': ar ? 'أسود' : 'Black'},
                              {
                                'value': 'Yellow',
                                'text': ar ? 'أصفر' : 'Yellow',
                              },
                            ],
                            multiple: true,
                            label: (item) => item['text'].toString(),
                            onChange: (field, value) => setState(
                              () => fields = {...fields, field: value},
                            ),
                          ),
                          const SizedBox(height: 16),
                          StudioSelect<String>(
                            label: ar ? 'الخامات' : 'Materials',
                            value: 'Wood',
                            options: [
                              for (final v in [
                                'Wood',
                                'Marble',
                                'Glass',
                                'Metal',
                                'Concrete',
                                'Fabric',
                                'Leather',
                                'Rattan',
                                'Ceramic',
                                'Velvet',
                              ])
                                StudioOption(v, v),
                            ],
                            onChanged: (value) {},
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          );
          await tester.runAsync(
            () => precacheImage(
              const AssetImage(AppConstants.logoAsset),
              tester.element(find.byType(StudioNavigation)),
            ),
          );
          await tester.pumpAndSettle();
          final name = '${ar ? 'ar' : 'en'}_${dark ? 'dark' : 'light'}';
          await snapshot(tester, 'form_$name');
          await tester.tap(find.byType(StudioSelect<String>).first);
          await tester.pumpAndSettle();
          expect(find.byType(BackdropFilter), findsWidgets);
          await snapshot(tester, 'panel_$name');
          await tester.tap(find.text(ar ? 'غرفة معيشة' : 'Living Room').last);
          await tester.pumpAndSettle();
          expect(fields[DesignField.space], 'Living Room');
          final chip = find.widgetWithText(FilterChip, ar ? 'أحمر' : 'Red');
          await tester.tap(chip);
          await tester.pumpAndSettle();
          expect(fields[DesignField.avoidColors], 'Red');
          await tester.tap(find.byType(StudioSelect<String>).last);
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField), 'mar');
          await tester.pumpAndSettle();
          expect(find.text('Marble'), findsOneWidget);
          expect(find.text('Concrete'), findsNothing);
          await tester.tap(find.byIcon(Icons.close_rounded).last);
          await tester.pumpAndSettle();
          expect(fields[DesignField.space], 'Living Room');
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
