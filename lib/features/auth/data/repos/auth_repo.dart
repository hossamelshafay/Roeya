import 'package:roeya/features/auth/domain/entities/auth_account.dart';
import 'package:roeya/features/auth/domain/entities/auth_issue.dart';

abstract interface class AuthRepository {
  Stream<AuthAccount?> watchAccount();
  Future<void> signIn({required String email, required String password});
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  });
  Future<void> resetPassword(String email);
  Future<void> sendVerificationEmail();
  Future<AuthAccount?> reloadAccount();
  Future<void> signOut();
  Future<void> requestPhoneCode({
    required String phone,
    int? resendToken,
    required void Function(String id, int? resendToken) onCodeSent,
    required void Function(String id) onTimeout,
    required void Function(Future<void> Function() signIn) onAutoVerified,
    required void Function(AuthIssue issue) onFailure,
  });
  Future<void> verifyPhoneCode(String id, String code);
}
