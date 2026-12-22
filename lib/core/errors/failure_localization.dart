import 'package:roeya/core/errors/failures.dart';
import 'package:roeya/core/localization/app_localizations.dart';

extension FailureLocalization on Failure {
  String localizedMessage(AppLocalizations strings) => switch (this) {
    NetworkFailure() => strings.networkError,
    CancelledFailure() => strings.cancelledError,
    AuthFailure(code: 'AUTH_UNAVAILABLE') =>
      strings.localeName == 'ar'
          ? 'خدمة التحقق من الحساب غير متاحة على الخادم (503).'
          : 'The server account verification service is unavailable (503).',
    AuthFailure(code: 'SESSION_REFRESH') =>
      strings.localeName == 'ar'
          ? 'تعذر تحديث الجلسة. سجل الدخول مرة أخرى.'
          : 'Your session could not be refreshed. Sign in again.',
    AuthFailure(code: 'VERIFICATION_REQUIRED') =>
      strings.localeName == 'ar'
          ? 'تحقق من حسابك للمتابعة.'
          : 'Verify your account to continue.',
    ServerFailure(statusCode: 429) =>
      strings.localeName == 'ar'
          ? 'طلبات كثيرة. حاول لاحقاً (429).'
          : 'Too many requests. Try again later (429).',
    ServerFailure(:final statusCode?) =>
      '${strings.serverError} (HTTP $statusCode)',
    ServerFailure() => strings.serverError,
    AuthFailure() => strings.authError,
    ValidationFailure() => strings.validationError,
    CacheFailure() => strings.cacheError,
    UnknownFailure() => strings.unknownError,
  };
}
