class AuthAccount {
  const AuthAccount({
    required this.uid,
    required this.emailVerified,
    this.email,
    this.displayName,
    this.photoUrl,
    this.phone,
  });

  final String uid;
  final bool emailVerified;
  final String? email, displayName, photoUrl, phone;

  bool get needsEmailVerification => email != null && !emailVerified;
  bool get hasSignInIdentity => email != null || (phone?.isNotEmpty ?? false);
}
