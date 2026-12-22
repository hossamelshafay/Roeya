import 'package:roeya/features/auth/presentation/manager/session_state.dart';
import 'package:roeya/core/routing/app_routes.dart';

String? studioRedirect({
  required String path,
  required SessionState session,
  required bool phoneEnabled,
}) {
  final account = session.account;
  if (!session.splashRevealed || session.status != SessionStatus.ready) {
    return path == AppRoutes.splash ? null : AppRoutes.splash;
  }
  if (path == AppRoutes.phone && !phoneEnabled) return AppRoutes.auth;
  final authPath =
      path == AppRoutes.auth ||
      path == AppRoutes.signUp ||
      path == AppRoutes.forgotPassword ||
      (path == AppRoutes.phone && phoneEnabled);
  if (account == null || !account.hasSignInIdentity) {
    return authPath ? null : AppRoutes.auth;
  }
  if (account.needsEmailVerification) {
    return path == AppRoutes.verifyEmail ? null : AppRoutes.verifyEmail;
  }
  return path == AppRoutes.splash ||
          path == AppRoutes.onboarding ||
          authPath ||
          path == AppRoutes.verifyEmail
      ? AppRoutes.home
      : null;
}
