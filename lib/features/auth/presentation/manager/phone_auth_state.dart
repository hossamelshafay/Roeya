part of 'phone_auth_cubit.dart';

class PhoneAuthState {
  const PhoneAuthState({
    this.requesting = false,
    this.verifying = false,
    this.codeSent = false,
    this.canResend = false,
    this.issue,
  });
  final bool requesting, verifying, codeSent, canResend;
  final AuthIssue? issue;
  bool get busy => requesting || verifying;
}
