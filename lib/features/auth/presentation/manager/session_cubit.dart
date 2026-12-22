import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'package:roeya/features/auth/data/repos/auth_repo.dart';
import 'package:roeya/features/auth/domain/entities/auth_account.dart';
import 'package:roeya/features/auth/presentation/manager/session_state.dart';

export 'package:roeya/features/auth/presentation/manager/session_state.dart';

@lazySingleton
class SessionCubit extends Cubit<SessionState> {
  SessionCubit(this._repository)
    : super(const SessionState(SessionStatus.loading)) {
    unawaited(retry());
  }

  final AuthRepository _repository;
  StreamSubscription<AuthAccount?>? _subscription;
  int _attempt = 0;

  Future<void> retry() async {
    if (isClosed) return;
    final attempt = ++_attempt;
    emit(
      SessionState(SessionStatus.loading, splashRevealed: state.splashRevealed),
    );
    void fail() {
      if (!isClosed && attempt == _attempt) {
        emit(
          SessionState(
            SessionStatus.error,
            splashRevealed: state.splashRevealed,
          ),
        );
      }
    }

    try {
      await _subscription?.cancel();
      if (isClosed || attempt != _attempt) return;
      _subscription = _repository.watchAccount().listen(
        (account) {
          if (isClosed || attempt != _attempt) return;
          emit(
            SessionState(
              SessionStatus.ready,
              account: account,
              splashRevealed: state.splashRevealed,
            ),
          );
        },
        onError: (Object error) => fail(),
        onDone: () {
          if (state.status == SessionStatus.loading) fail();
        },
      );
    } catch (_) {
      fail();
    }
  }

  void revealSplash() {
    if (!state.splashRevealed) {
      emit(
        SessionState(
          state.status,
          account: state.account,
          splashRevealed: true,
        ),
      );
    }
  }

  @override
  @disposeMethod
  Future<void> close() async {
    ++_attempt;
    await _subscription?.cancel();
    await super.close();
  }
}
