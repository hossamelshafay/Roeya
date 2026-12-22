import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:roeya/features/settings/data/repos/account_repo.dart';
import 'package:roeya/features/settings/presentation/manager/account_action_cubit.dart';

void main() {
  test(
    'submits once and emits success after the repository finishes',
    () async {
      final repository = _AccountRepository();
      final cubit = AccountActionCubit(repository);
      addTearDown(cubit.close);

      final pending = cubit.update('owner', AccountAction.name, 'Mona', '');
      await cubit.update('owner', AccountAction.name, 'Duplicate', '');
      expect(cubit.state.busy, isTrue);
      expect(repository.updatedNames, ['Mona']);

      repository.pending.complete();
      await pending;
      expect(cubit.state.saved, isTrue);
      expect(cubit.state.busy, isFalse);
    },
  );

  test('ignores SMS callbacks from an older resend attempt', () async {
    final repository = _AccountRepository();
    final cubit = AccountActionCubit(repository);
    addTearDown(cubit.close);

    await cubit.requestCode('+12025550101');
    repository.sent.first('old-id', 1);
    await cubit.requestCode('+12025550101');
    repository.sent.last('new-id', 2);
    repository.timeouts.first('stale-id');

    expect(cubit.state.verificationId, 'new-id');
    expect(cubit.state.resendToken, 2);
    expect(repository.resendTokens, [null, 1]);
  });
}

class _AccountRepository implements AccountRepository {
  final pending = Completer<void>();
  final updatedNames = <String>[];
  final sent = <void Function(String, int?)>[];
  final timeouts = <void Function(String)>[];
  final resendTokens = <int?>[];

  @override
  Future<void> update(
    String owner,
    AccountAction action,
    String value,
    String password,
  ) {
    updatedNames.add(value);
    return pending.future;
  }

  @override
  Future<void> requestDeletionCode(
    String phone, {
    int? resendToken,
    required void Function(AccountReauthentication) completed,
    required void Function(String) failed,
    required void Function(String, int?) sent,
    required void Function(String) timedOut,
  }) async {
    this.sent.add(sent);
    timeouts.add(timedOut);
    resendTokens.add(resendToken);
  }

  @override
  String accountErrorCode(Object error) => 'test-error';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
