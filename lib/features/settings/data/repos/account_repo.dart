enum AccountAction { name, email, password, delete }

/// Reauthenticates the current account using automatic SMS verification.
typedef AccountReauthentication = Future<void> Function();

abstract interface class AccountRepository {
  Future<void> update(
    String owner,
    AccountAction action,
    String value,
    String password,
  );
  Future<void> requestDeletionCode(
    String phone, {
    int? resendToken,
    required void Function(AccountReauthentication) completed,
    required void Function(String) failed,
    required void Function(String, int?) sent,
    required void Function(String) timedOut,
  });
  Future<void> deleteWithVerification(
    String owner, {
    required String password,
    String? verificationId,
    String? smsCode,
    AccountReauthentication? automatic,
  });
  String accountErrorCode(Object error);
}
