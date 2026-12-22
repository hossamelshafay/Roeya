import 'package:flutter_test/flutter_test.dart';
import 'package:roeya/core/constants/feature_flags.dart';
import 'package:roeya/features/projects/data/repos/project_repo.dart';
import 'package:roeya/features/settings/data/data_sources/account_cleanup_source.dart';
import 'package:roeya/features/settings/data/data_sources/firebase_account_source.dart';
import 'package:roeya/features/settings/data/repos/account_repo.dart';
import 'package:roeya/features/settings/data/repos/account_repo_impl.dart';

void main() {
  test(
    'account deletion reauthenticates, cleans data, then deletes auth',
    () async {
      final events = <String>[];
      final repository = AccountRepositoryImpl(
        _FirebaseAccountSource(events),
        _Projects(events),
        _Cleanup(events),
      );

      await repository.deleteWithVerification('owner', password: 'secret');

      expect(events, [
        'reauthenticate',
        'projects',
        if (FeatureFlags.firestoreProfile) 'profile',
        'planner',
        'delete-account',
      ]);
    },
  );
}

class _FirebaseAccountSource implements FirebaseAccountSource {
  _FirebaseAccountSource(this.events);
  final List<String> events;

  @override
  String accountErrorCode(Object error) => '';

  @override
  Future<void> delete(String owner) async => events.add('delete-account');

  @override
  Future<void> reauthenticateForDeletion(
    String owner, {
    required String password,
    String? verificationId,
    String? smsCode,
    AccountReauthentication? automatic,
  }) async => events.add('reauthenticate');

  @override
  Future<void> requestDeletionCode(
    String phone, {
    int? resendToken,
    required void Function(AccountReauthentication) completed,
    required void Function(String) failed,
    required void Function(String, int?) sent,
    required void Function(String) timedOut,
  }) async {}

  @override
  Future<void> update(
    String owner,
    AccountAction action,
    String value,
    String password,
  ) async {}

  @override
  void verifyOwner(String owner) {}
}

class _Projects implements ProjectRepository {
  _Projects(this.events);
  final List<String> events;

  @override
  Future<void> deleteAllForOwner(String uid) async => events.add('projects');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Cleanup implements AccountCleanupSource {
  _Cleanup(this.events);
  final List<String> events;

  @override
  Future<void> deletePlanner(String owner) async => events.add('planner');

  @override
  Future<void> deleteProfile(String owner) async => events.add('profile');
}
