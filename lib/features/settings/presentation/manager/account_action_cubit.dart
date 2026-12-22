import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repos/account_repo.dart';

part 'account_action_state.dart';

class AccountActionCubit extends Cubit<AccountActionState> {
  AccountActionCubit(this._repository) : super(const AccountActionState());

  final AccountRepository _repository;
  int _verificationAttempt = 0;

  void clearError() {
    if (state.error != null && !state.busy) emit(state.withStatus());
  }

  Future<void> update(
    String owner,
    AccountAction action,
    String value,
    String password,
  ) => _submit(() => _repository.update(owner, action, value, password));

  Future<void> requestCode(String phone) async {
    if (state.busy || state.sending || state.saved) return;
    final attempt = ++_verificationAttempt;
    emit(
      AccountActionState(
        sending: true,
        verificationId: state.verificationId,
        resendToken: state.resendToken,
      ),
    );
    bool active() => !isClosed && attempt == _verificationAttempt;
    void failed(String error) {
      if (active()) emit(state.withStatus(sending: false, error: error));
    }

    try {
      await _repository.requestDeletionCode(
        phone,
        resendToken: state.resendToken,
        completed: (proof) {
          if (!active()) return;
          emit(
            AccountActionState(
              automatic: proof,
              verificationId: state.verificationId,
              resendToken: state.resendToken,
            ),
          );
        },
        failed: failed,
        sent: (id, token) {
          if (!active()) return;
          emit(
            AccountActionState(
              verificationId: id,
              resendToken: token,
              automatic: state.automatic,
            ),
          );
        },
        timedOut: (id) {
          if (!active()) return;
          emit(
            AccountActionState(
              verificationId: id,
              resendToken: state.resendToken,
              automatic: state.automatic,
            ),
          );
        },
      );
    } catch (error) {
      failed(_repository.accountErrorCode(error));
    }
  }

  Future<void> delete(
    String owner, {
    required String password,
    String? smsCode,
  }) {
    _verificationAttempt++;
    return _submit(
      () => _repository.deleteWithVerification(
        owner,
        password: password,
        verificationId: state.verificationId,
        smsCode: smsCode,
        automatic: state.automatic,
      ),
    );
  }

  Future<void> _submit(Future<void> Function() action) async {
    if (state.busy || state.saved) return;
    emit(state.withStatus(busy: true, sending: false));
    try {
      await action();
      if (!isClosed) emit(state.withStatus(saved: true));
    } catch (error) {
      if (!isClosed) {
        emit(state.withStatus(error: _repository.accountErrorCode(error)));
      }
    }
  }
}
