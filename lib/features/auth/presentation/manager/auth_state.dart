part of 'auth_cubit.dart';

enum AuthNotice { resetSent, verificationSent, verificationPending }

enum AuthInputIssue {
  required,
  email,
  passwordLength,
  passwordMismatch,
  phone,
  code,
}

class AuthState {
  const AuthState({this.busy = false, this.issue, this.notice});
  final bool busy;
  final AuthIssue? issue;
  final AuthNotice? notice;
}
