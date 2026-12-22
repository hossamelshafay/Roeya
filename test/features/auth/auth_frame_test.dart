import 'package:roeya/core/localization/app_localization_delegates.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roeya/core/localization/app_localizations.dart';
import 'package:roeya/core/theme/app_theme.dart';
import 'package:roeya/core/widgets/studio_controls.dart';
import 'package:roeya/features/auth/presentation/widgets/auth_frame.dart';

void main() {
  testWidgets('auth header uses the transparent brand logo without a tile', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.light,
        home: const AuthFrame(
          title: 'Sign in',
          description: 'Welcome',
          child: SizedBox.shrink(),
        ),
      ),
    );

    final logo = tester.widget<StudioLogo>(find.byType(StudioLogo));
    final image = tester.widget<Image>(
      find.descendant(
        of: find.byType(StudioLogo),
        matching: find.byType(Image),
      ),
    );
    expect(logo.width, 64);
    expect(logo.fit, BoxFit.contain);
    expect(image.image, isA<AssetImage>());
    expect((image.image as AssetImage).assetName, 'assets/logo.png');
    expect(
      find.ancestor(
        of: find.byType(StudioLogo),
        matching: find.byType(DecoratedBox),
      ),
      findsNothing,
    );
  });

  for (final locale in ['en', 'ar']) {
    for (final brightness in Brightness.values) {
      testWidgets('Auth form scrolls with keyboard: $locale $brightness', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final email = TextEditingController();
        final password = TextEditingController();
        addTearDown(email.dispose);
        addTearDown(password.dispose);
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(locale),
            localizationsDelegates: appLocalizationDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.forLocale(brightness, arabic: locale == 'ar'),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(2),
                viewInsets: const EdgeInsets.only(bottom: 280),
              ),
              child: child!,
            ),
            home: Builder(
              builder: (context) {
                final strings = AppLocalizations.of(context);
                return AuthFrame(
                  title: strings.login,
                  description: strings.authWelcome,
                  child: Column(
                    children: [
                      StudioField(
                        controller: email,
                        label: strings.emailLabel,
                        ltr: true,
                      ),
                      StudioField(
                        controller: password,
                        label: strings.passwordLabel,
                        secret: true,
                        visibilityLabel: strings.passwordVisibility,
                      ),
                      StudioButton(label: strings.login, onPressed: () {}),
                    ],
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byType(StudioButton));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          Directionality.of(tester.element(find.byType(AuthFrame))),
          locale == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        );
      });
    }
  }
}
