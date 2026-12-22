import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roeya/core/localization/app_localization_delegates.dart';
import 'package:roeya/core/localization/app_localizations.dart';
import 'package:roeya/core/theme/app_theme.dart';
import 'package:roeya/core/utils/result.dart';
import 'package:roeya/features/settings/data/repos/settings_repo.dart';
import 'package:roeya/features/settings/presentation/manager/app_settings_cubit.dart';
import 'package:roeya/features/settings/presentation/views/settings_view.dart';

void main() {
  testWidgets('settings title scrolls away and returns with the content', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 420);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final settings = AppSettingsCubit(_TestSettingsRepository());
    await tester.pumpWidget(
      BlocProvider.value(
        value: settings,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: appLocalizationDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light,
          home: const SettingsView(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    final header = find.byKey(const ValueKey('settings-scroll-header'));
    final initialHeaderPosition = tester.getTopLeft(header);
    final scrollable = find.byType(SingleChildScrollView);
    final scrollState = tester.state<ScrollableState>(
      find.descendant(of: scrollable, matching: find.byType(Scrollable)),
    );
    final initialScrollOffset = scrollState.position.pixels;

    await tester.drag(scrollable, const Offset(0, -300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(scrollState.position.pixels, greaterThan(initialScrollOffset));
    expect(tester.getTopLeft(header).dy, lessThan(initialHeaderPosition.dy));
    expect(tester.getRect(header).bottom, lessThan(0));

    await tester.drag(scrollable, const Offset(0, 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(scrollState.position.pixels, closeTo(initialScrollOffset, 1));
    expect(tester.getTopLeft(header).dy, closeTo(initialHeaderPosition.dy, 1));
    await settings.close();
  });
}

class _TestSettingsRepository implements SettingsRepository {
  @override
  ThemePreference get themeMode => ThemePreference.light;

  @override
  String get localeCode => 'en';

  @override
  ResultVoid saveLocale(String localeCode) async => const Right(unit);

  @override
  ResultVoid saveThemeMode(ThemePreference mode) async => const Right(unit);
}
