import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roeya/features/settings/presentation/manager/account_action_cubit.dart';
import 'package:roeya/core/localization/app_localization_delegates.dart';
import 'package:roeya/core/localization/app_localizations.dart';
import 'package:roeya/core/theme/app_theme.dart';
import 'package:roeya/features/auth/domain/entities/auth_account.dart';
import 'package:roeya/features/settings/data/repos/account_repo.dart';
import 'package:roeya/features/settings/presentation/widgets/account_controls.dart';
import 'package:roeya/features/settings/presentation/views/account_edit_page.dart';
import 'package:roeya/features/settings/presentation/views/delete_account_view.dart';

const _account = AuthAccount(
  uid: 'owner',
  emailVerified: true,
  email: 'old@example.com',
  displayName: 'Mona',
);

class _AccountUpdates extends Fake implements AccountRepository {
  final calls = <(String, AccountAction, String, String)>[];
  final deletions = <(String, String, AuthCredential?)>[];
  Completer<void>? pending;

  @override
  String accountErrorCode(Object error) =>
      error is FirebaseAuthException ? error.code : '';

  @override
  Future<void> deleteWithVerification(
    String owner, {
    required String password,
    String? verificationId,
    String? smsCode,
    AccountReauthentication? automatic,
  }) => deleteAccount(owner, password: password);

  @override
  Future<void> update(
    String owner,
    AccountAction action,
    String value,
    String password,
  ) {
    calls.add((owner, action, value, password));
    return pending?.future ?? Future<void>.value();
  }

  Future<void> deleteAccount(
    String owner, {
    required String password,
    AuthCredential? reauthenticationCredential,
  }) {
    deletions.add((owner, password, reauthenticationCredential));
    return pending?.future ?? Future<void>.value();
  }
}

Future<void> _showSettings(
  WidgetTester tester, {
  AuthAccount account = _account,
  required AccountRepository repository,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(430, 960);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      localizationsDelegates: appLocalizationDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        bottomNavigationBar: const Text('App navigation'),
        body: Navigator(
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            builder: (_) => AccountControls(
              account: account,
              createActions: () => AccountActionCubit(repository),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _open(
  WidgetTester tester,
  String label,
  Type page,
  AccountRepository updates,
) async {
  await _showSettings(tester, repository: updates);
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
  expect(find.byType(page), findsOneWidget);
  expect(find.byType(AlertDialog), findsNothing);
  expect(find.text('App navigation'), findsNothing);
}

Future<void> _save(WidgetTester tester) async {
  final button = find.text('Save Changes');
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pump();
}

void main() {
  late _AccountUpdates updates;
  setUp(() {
    updates = _AccountUpdates();
  });

  testWidgets('phone accounts keep name and deletion controls only', (
    tester,
  ) async {
    await _showSettings(
      tester,
      repository: updates,
      account: const AuthAccount(
        uid: 'phone-owner',
        phone: '+12025550101',
        emailVerified: false,
      ),
    );
    expect(find.text('Edit display name'), findsOneWidget);
    expect(find.text('Change email address'), findsNothing);
    expect(find.text('Change password'), findsNothing);
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    expect(find.byType(DeleteAccountView), findsOneWidget);
    expect(
      find.text('Verify the phone number on your account before deletion.'),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsNothing);
    expect(updates.calls, isEmpty);
  });

  testWidgets('deletion requires confirmation and reports Firebase errors', (
    tester,
  ) async {
    await _showSettings(tester, repository: updates);
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    expect(find.byType(DeleteAccountView), findsOneWidget);

    final deleteButton = find.text('Permanently delete account');
    expect(
      tester
          .widget<FilledButton>(
            find.ancestor(
              of: deleteButton,
              matching: find.byType(FilledButton),
            ),
          )
          .onPressed,
      isNull,
    );
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'current-password');
    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();

    updates.pending = Completer<void>();
    await tester.ensureVisible(deleteButton);
    expect(
      tester
          .widget<FilledButton>(
            find.ancestor(
              of: deleteButton,
              matching: find.byType(FilledButton),
            ),
          )
          .onPressed,
      isNotNull,
    );
    await tester.tap(deleteButton);
    await tester.pump();
    expect(updates.deletions.single.$1, 'owner');
    expect(updates.deletions.single.$2, 'current-password');
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    updates.pending!.completeError(
      FirebaseAuthException(code: 'wrong-password'),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(
        'That password could not verify your account. Check it and try again.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('name is prefilled, rejects blanks and returns after saving', (
    tester,
  ) async {
    await _open(tester, 'Edit display name', EditNamePage, updates);
    final field = find.byType(TextFormField);
    expect(tester.widget<TextFormField>(field).controller!.text, 'Mona');
    await tester.enterText(field, '   ');
    await _save(tester);
    expect(updates.calls, isEmpty);

    await tester.enterText(field, 'Mona Ali');
    await _save(tester);
    await tester.pumpAndSettle();
    expect(updates.calls.single, ('owner', AccountAction.name, 'Mona Ali', ''));
    expect(find.text('Name updated'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(AccountControls), findsOneWidget);
  });

  testWidgets('email needs reauthentication and awaits inbox verification', (
    tester,
  ) async {
    await _open(tester, 'Change email address', ChangeEmailPage, updates);
    final fields = find.byType(TextFormField);
    const email = 'new@example.com';
    await tester.enterText(fields.last, email);
    await _save(tester);
    expect(updates.calls, isEmpty);
    await tester.enterText(fields.first, 'incorrect');
    await tester.enterText(fields.last, 'invalid');
    await _save(tester);
    expect(updates.calls, isEmpty);

    await tester.enterText(fields.last, email);
    updates.pending = Completer<void>();
    await _save(tester);
    updates.pending!.completeError(
      FirebaseAuthException(code: 'wrong-password'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Check your current password.'), findsOneWidget);
    expect(find.text('Check your inbox'), findsNothing);

    updates.pending = null;
    await tester.enterText(fields.first, ' current ');
    await _save(tester);
    await tester.pumpAndSettle();
    expect(updates.calls, [
      ('owner', AccountAction.email, email, 'incorrect'),
      ('owner', AccountAction.email, email, ' current '),
    ]);
    expect(find.text('Check your inbox'), findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);
  });

  testWidgets('password validation, exact credentials and single submission', (
    tester,
  ) async {
    await _open(tester, 'Change password', ChangePasswordPage, updates);
    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(3));
    for (final field in tester.widgetList<TextField>(find.byType(TextField))) {
      expect(field.obscureText, isTrue);
    }
    const current = ' current ';
    const next = ' new password ';
    await tester.enterText(fields.first, current);
    for (final (value, confirmation) in [
      ('short', 'short'),
      (current, current),
      (next, next.trim()),
    ]) {
      await tester.enterText(fields.at(1), value);
      await tester.enterText(fields.last, confirmation);
      await _save(tester);
      expect(updates.calls, isEmpty);
    }

    await tester.enterText(fields.last, next);
    updates.pending = Completer<void>();
    await _save(tester);
    final button = find.byType(FilledButton);
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    await tester.tap(button);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ChangePasswordPage), findsOneWidget);
    expect(updates.calls.single, (
      'owner',
      AccountAction.password,
      next,
      current,
    ));

    updates.pending!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Password changed'), findsOneWidget);
    expect(fields, findsNothing);
  });
}
