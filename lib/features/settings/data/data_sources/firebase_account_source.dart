import 'package:firebase_auth/firebase_auth.dart';
import 'package:injectable/injectable.dart';

import '../repos/account_repo.dart';

@lazySingleton
class FirebaseAccountSource {
  const FirebaseAccountSource(this._auth);

  final FirebaseAuth _auth;

  String accountErrorCode(Object error) =>
      error is FirebaseAuthException ? error.code : '';

  void verifyOwner(String owner) {
    if (_auth.currentUser?.uid != owner) {
      throw StateError('Session changed');
    }
  }

  Future<void> requestDeletionCode(
    String phone, {
    int? resendToken,
    required void Function(AccountReauthentication) completed,
    required void Function(String) failed,
    required void Function(String, int?) sent,
    required void Function(String) timedOut,
  }) async {
    try {
      final user = _auth.currentUser ?? (throw StateError('Session ended'));
      await _auth.verifyPhoneNumber(
        phoneNumber: phone,
        timeout: const Duration(seconds: 60),
        forceResendingToken: resendToken,
        verificationCompleted: (credential) => completed(() async {
          if (_auth.currentUser?.uid != user.uid) {
            throw StateError('Session changed');
          }
          await user.reauthenticateWithCredential(credential);
          verifyOwner(user.uid);
        }),
        verificationFailed: (error) => failed(error.code),
        codeSent: sent,
        codeAutoRetrievalTimeout: timedOut,
      );
    } catch (error) {
      failed(accountErrorCode(error));
    }
  }

  Future<void> update(
    String owner,
    AccountAction action,
    String value,
    String password,
  ) async {
    verifyOwner(owner);
    final user = _auth.currentUser;
    if (user == null) throw StateError('Session ended');
    if (action == AccountAction.name) {
      await user.updateDisplayName(value.trim());
      return;
    }
    if (user.email case final email?) {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: password),
      );
    } else {
      final signedIn = (await user.getIdTokenResult(true)).authTime;
      if (signedIn == null ||
          DateTime.now().difference(signedIn) > const Duration(minutes: 2)) {
        throw FirebaseAuthException(code: 'requires-recent-login');
      }
    }
    verifyOwner(owner);
    switch (action) {
      case AccountAction.email:
        await user.verifyBeforeUpdateEmail(value.trim());
      case AccountAction.password:
        await user.updatePassword(value);
      case AccountAction.name:
        break;
      case AccountAction.delete:
        throw StateError('Deletion must use the account deletion flow');
    }
  }

  Future<void> reauthenticateForDeletion(
    String owner, {
    required String password,
    String? verificationId,
    String? smsCode,
    AccountReauthentication? automatic,
  }) async {
    verifyOwner(owner);
    final user = _auth.currentUser;
    if (user == null) throw StateError('Session ended');
    if (automatic != null) {
      await automatic();
    } else if (verificationId != null && smsCode != null) {
      await user.reauthenticateWithCredential(
        PhoneAuthProvider.credential(
          verificationId: verificationId,
          smsCode: smsCode,
        ),
      );
    } else if (user.email case final email?) {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: password),
      );
    } else {
      final signedIn = (await user.getIdTokenResult(true)).authTime;
      if (signedIn == null ||
          DateTime.now().difference(signedIn) > const Duration(minutes: 2)) {
        throw FirebaseAuthException(code: 'requires-recent-login');
      }
    }
    verifyOwner(owner);
  }

  Future<void> delete(String owner) async {
    verifyOwner(owner);
    final user = _auth.currentUser;
    if (user == null) throw StateError('Session ended');
    await user.delete();
  }
}
