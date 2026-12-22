import '../data_sources/account_cleanup_source.dart';

import '../../../../core/constants/feature_flags.dart';
import '../data_sources/firebase_account_source.dart';

import 'package:roeya/features/projects/data/repos/project_repo.dart';

import 'account_repo.dart';

class AccountRepositoryImpl implements AccountRepository {
  AccountRepositoryImpl(this._auth, this.projects, this._cleanup);

  final FirebaseAccountSource _auth;
  final ProjectRepository projects;
  final AccountCleanupSource _cleanup;

  @override
  String accountErrorCode(Object error) => _auth.accountErrorCode(error);

  @override
  Future<void> requestDeletionCode(
    String phone, {
    int? resendToken,
    required void Function(AccountReauthentication) completed,
    required void Function(String) failed,
    required void Function(String, int?) sent,
    required void Function(String) timedOut,
  }) async {
    await _auth.requestDeletionCode(
      phone,
      resendToken: resendToken,
      completed: completed,
      failed: failed,
      sent: sent,
      timedOut: timedOut,
    );
  }

  @override
  Future<void> deleteWithVerification(
    String owner, {
    required String password,
    String? verificationId,
    String? smsCode,
    AccountReauthentication? automatic,
  }) async {
    await _deleteAccount(
      owner,
      password: password,
      verificationId: verificationId,
      smsCode: smsCode,
      automatic: automatic,
    );
  }

  @override
  Future<void> update(
    String owner,
    AccountAction action,
    String value,
    String password,
  ) async {
    if (action == AccountAction.delete) {
      await _deleteAccount(owner, password: password);
      return;
    }
    await _auth.update(owner, action, value, password);
  }

  Future<void> _deleteAccount(
    String owner, {
    required String password,
    String? verificationId,
    String? smsCode,
    AccountReauthentication? automatic,
  }) async {
    await _auth.reauthenticateForDeletion(
      owner,
      password: password,
      verificationId: verificationId,
      smsCode: smsCode,
      automatic: automatic,
    );
    await projects.deleteAllForOwner(owner);
    if (FeatureFlags.firestoreProfile) {
      _auth.verifyOwner(owner);
      await _cleanup.deleteProfile(owner);
    }
    await _cleanup.deletePlanner(owner);
    await _auth.delete(owner);
  }
}
