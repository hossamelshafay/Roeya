import 'package:roeya/features/settings/presentation/manager/account_action_cubit.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roeya/core/localization/app_localization_delegates.dart';
import 'package:roeya/core/localization/app_localizations.dart';
import 'package:roeya/core/theme/app_theme.dart';
import 'package:roeya/features/auth/domain/entities/auth_account.dart';
import 'package:roeya/features/settings/presentation/views/account_edit_page.dart';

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
      find.byKey(const ValueKey('account-capture')),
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

  final account = const AuthAccount(
    uid: 'visual-owner',
    email: 'mona@example.com',
    emailVerified: true,
    displayName: 'Mona',
  );

  for (final arabic in [false, true]) {
    for (final dark in [false, true]) {
      for (final (label, page) in [
        (
          'name',
          EditNamePage(account: account, createActions: _unusedAccountActions),
        ),
        (
          'email',
          ChangeEmailPage(
            account: account,
            createActions: _unusedAccountActions,
          ),
        ),
        (
          'password',
          ChangePasswordPage(
            account: account,
            createActions: _unusedAccountActions,
          ),
        ),
      ]) {
        testWidgets(
          'account $label renders ${arabic ? 'Arabic' : 'English'} ${dark ? 'dark' : 'light'}',
          (tester) async {
            tester.view.physicalSize = const Size(430, 960);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            await tester.pumpWidget(
              RepaintBoundary(
                key: const ValueKey('account-capture'),
                child: MaterialApp(
                  theme: AppTheme.forLocale(
                    dark ? Brightness.dark : Brightness.light,
                    arabic: arabic,
                  ),
                  locale: Locale(arabic ? 'ar' : 'en'),
                  localizationsDelegates: appLocalizationDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: page,
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(find.byType(TextFormField), findsWidgets);
            expect(
              find.text(arabic ? 'حفظ التغييرات' : 'Save Changes'),
              findsOneWidget,
            );
            await snapshot(
              tester,
              'account_${label}_${arabic ? 'ar' : 'en'}_${dark ? 'dark' : 'light'}',
            );
          },
        );
      }
    }
  }
}

AccountActionCubit _unusedAccountActions() =>
    throw StateError('Visual test does not submit account changes.');
