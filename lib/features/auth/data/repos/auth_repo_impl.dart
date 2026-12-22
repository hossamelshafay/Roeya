import '../data_sources/firebase_auth_source.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:injectable/injectable.dart';

import 'package:roeya/features/auth/domain/entities/auth_account.dart';
import 'package:roeya/features/auth/domain/entities/auth_issue.dart';
import 'package:roeya/features/auth/data/repos/auth_repo.dart';

@LazySingleton(as: AuthRepository)
class AuthRepositoryImp implements AuthRepository {
  const AuthRepositoryImp(this._source);
  final FirebaseAuthSource _source;

  static AuthAccount? _account(User? user) => user == null
      ? null
      : AuthAccount(
          uid: user.uid,
          email: user.email,
          emailVerified: user.emailVerified,
          displayName: user.displayName,
          photoUrl: user.photoURL,
          phone: user.phoneNumber,
        );

  @override
  Stream<AuthAccount?> watchAccount() => _source.watch().map(_account);

  @override
  Future<void> signIn({required String email, required String password}) =>
      _run(() => _source.signIn(email, password));

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) => _run(() => _source.signUp(name, email, password));

  @override
  Future<void> resetPassword(String email) =>
      _run(() => _source.resetPassword(email));

  @override
  Future<void> sendVerificationEmail() => _run(_source.sendVerificationEmail);

  @override
  Future<AuthAccount?> reloadAccount() =>
      _run(() async => _account(await _source.reloadAccount()));

  @override
  Future<void> signOut() => _run(_source.signOut);

  @override
  Future<void> requestPhoneCode({
    required String phone,
    int? resendToken,
    required void Function(String, int?) onCodeSent,
    required void Function(String) onTimeout,
    required void Function(Future<void> Function()) onAutoVerified,
    required void Function(AuthIssue) onFailure,
  }) => _run(
    () => _source.requestPhoneCode(
      phone: phone,
      resendToken: resendToken,
      onCodeSent: onCodeSent,
      onTimeout: onTimeout,
      onAutoVerified: (complete) => onAutoVerified(() => _run(complete)),
      onFailure: (error) => onFailure(_issue(error)),
    ),
  );

  @override
  Future<void> verifyPhoneCode(String id, String code) =>
      _run(() => _source.verifyPhoneCode(id, code));

  Future<T> _run<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on FirebaseAuthException catch (error) {
      throw _issue(error);
    }
  }

  static AuthIssue _issue(FirebaseAuthException error) => switch (error.code) {
    'invalid-email' => AuthIssue.invalidEmail,
    'invalid-credential' ||
    'invalid-login-credentials' ||
    'wrong-password' ||
    'user-not-found' => AuthIssue.invalidCredentials,
    'email-already-in-use' => AuthIssue.emailInUse,
    'weak-password' => AuthIssue.weakPassword,
    'user-disabled' => AuthIssue.disabled,
    'network-request-failed' => AuthIssue.network,
    'too-many-requests' => AuthIssue.rateLimited,
    'operation-not-allowed' ||
    'app-not-authorized' ||
    'invalid-app-credential' ||
    'missing-app-credential' ||
    'invalid-api-key' => AuthIssue.providerUnavailable,
    'captcha-check-failed' ||
    'missing-client-identifier' ||
    'missing-activity-for-recaptcha' ||
    'web-context-canceled' ||
    'web-context-already-presented' => AuthIssue.recaptcha,
    'quota-exceeded' ||
    'sms-region-not-allowed' ||
    'billing-not-enabled' => AuthIssue.smsUnavailable,
    'invalid-phone-number' || 'missing-phone-number' => AuthIssue.invalidPhone,
    'invalid-verification-code' ||
    'missing-verification-code' => AuthIssue.invalidCode,
    'session-expired' ||
    'code-expired' ||
    'invalid-verification-id' => AuthIssue.expiredCode,
    'user-token-expired' ||
    'invalid-user-token' ||
    'requires-recent-login' => AuthIssue.sessionLost,
    _ => AuthIssue.unknown,
  };
}
