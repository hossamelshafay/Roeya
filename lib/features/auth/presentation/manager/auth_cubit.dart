import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'package:roeya/features/auth/data/repos/auth_repo.dart';
import 'package:roeya/features/auth/domain/entities/auth_issue.dart';

part 'auth_state.dart';

@injectable
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repository) : super(const AuthState());
  final AuthRepository _repository;

  static AuthInputIssue? nameIssue(String? value) =>
      value == null || value.trim().isEmpty ? AuthInputIssue.required : null;
  static AuthInputIssue? emailIssue(String? value) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value?.trim() ?? '')
      ? null
      : AuthInputIssue.email;
  static AuthInputIssue? passwordIssue(String? value, {bool creating = false}) {
    if (value == null || value.isEmpty) return AuthInputIssue.required;
    return creating && value.length < 6 ? AuthInputIssue.passwordLength : null;
  }

  static AuthInputIssue? confirmationIssue(String? value, String password) =>
      value == password ? null : AuthInputIssue.passwordMismatch;

  Future<void> signIn(String email, String password) => _run(() async {
    await _repository.signIn(email: email.trim(), password: password);
    return null;
  });

  Future<void> signUp(String name, String email, String password) =>
      _run(() async {
        await _repository.signUp(
          name: name.trim(),
          email: email.trim(),
          password: password,
        );
        return null;
      });

  Future<void> reset(String email) => _run(() async {
    try {
      await _repository.resetPassword(email.trim());
    } on AuthIssue catch (issue) {
      if (issue != AuthIssue.invalidCredentials) rethrow;
    }
    return AuthNotice.resetSent;
  });

  Future<void> sendVerification() => _run(() async {
    await _repository.sendVerificationEmail();
    return AuthNotice.verificationSent;
  });

  Future<void> checkVerification() => _run(() async {
    final account = await _repository.reloadAccount();
    if (account == null) throw AuthIssue.sessionLost;
    return account.needsEmailVerification
        ? AuthNotice.verificationPending
        : null;
  });

  Future<void> signOut() => _run(() async {
    await _repository.signOut();
    return null;
  });

  Future<void> _run(Future<AuthNotice?> Function() action) async {
    if (state.busy || isClosed) return;
    emit(const AuthState(busy: true));
    try {
      final notice = await action();
      if (!isClosed) emit(AuthState(notice: notice));
    } catch (error) {
      if (!isClosed) {
        emit(AuthState(issue: error is AuthIssue ? error : AuthIssue.unknown));
      }
    }
  }
}
