import 'package:firebase_auth/firebase_auth.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/auth_issue.dart';

@lazySingleton
class FirebaseAuthSource {
  const FirebaseAuthSource(this._auth);

  final FirebaseAuth _auth;

  Stream<User?> watch() => _auth.userChanges();

  User get _current => _auth.currentUser ?? (throw AuthIssue.sessionLost);

  Future<void> signIn(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email, password: password);

  Future<void> signUp(String name, String email, String password) async {
    final result = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await result.user?.updateDisplayName(name);
  }

  Future<void> resetPassword(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  Future<void> sendVerificationEmail() => _current.sendEmailVerification();

  Future<User> reloadAccount() async {
    final before = _current;
    await before.reload();
    final updated = _current;
    if (updated.uid != before.uid) throw AuthIssue.sessionLost;
    // The refreshed account can reflect verification before its cached token.
    if (updated.emailVerified || updated.phoneNumber != null) {
      await updated.getIdToken(true);
    }
    final current = _current;
    if (current.uid != before.uid) throw AuthIssue.sessionLost;
    return current;
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> requestPhoneCode({
    required String phone,
    int? resendToken,
    required void Function(String, int?) onCodeSent,
    required void Function(String) onTimeout,
    required void Function(Future<void> Function()) onAutoVerified,
    required void Function(FirebaseAuthException) onFailure,
  }) => _auth.verifyPhoneNumber(
    phoneNumber: phone,
    timeout: const Duration(seconds: 60),
    forceResendingToken: resendToken,
    verificationCompleted: (credential) =>
        onAutoVerified(() => _auth.signInWithCredential(credential)),
    verificationFailed: onFailure,
    codeSent: onCodeSent,
    codeAutoRetrievalTimeout: onTimeout,
  );

  Future<void> verifyPhoneCode(String id, String code) =>
      _auth.signInWithCredential(
        PhoneAuthProvider.credential(verificationId: id, smsCode: code),
      );
}
