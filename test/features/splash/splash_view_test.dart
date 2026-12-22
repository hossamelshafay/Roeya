import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roeya/core/localization/app_localization_delegates.dart';
import 'package:roeya/core/localization/app_localizations.dart';
import 'package:roeya/core/theme/app_theme.dart';
import 'package:roeya/features/auth/data/repos/auth_repo.dart';
import 'package:roeya/features/auth/domain/entities/auth_account.dart';
import 'package:roeya/features/auth/presentation/manager/session_cubit.dart';
import 'package:roeya/features/splash/presentation/views/splash_view.dart';

class _Auth implements AuthRepository {
  @override
  Stream<AuthAccount?> watchAccount() => Stream.value(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('splash reveals only when the five-second animation completes', (
    tester,
  ) async {
    final session = SessionCubit(_Auth());
    addTearDown(session.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: appLocalizationDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SplashView(session: session),
      ),
    );

    expect(session.state.splashRevealed, isFalse);
    await tester.pump(const Duration(milliseconds: 4999));
    expect(session.state.splashRevealed, isFalse);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 17));
    expect(session.state.splashRevealed, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('splash respects reduced-motion accessibility settings', (
    tester,
  ) async {
    final session = SessionCubit(_Auth());
    addTearDown(session.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: appLocalizationDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: SplashView(session: session),
      ),
    );
    await tester.pump();

    expect(session.state.splashRevealed, isTrue);
    expect(tester.takeException(), isNull);
  });
}
