import '../../../../core/localization/app_localizations.dart';
import '../../domain/entities/auth_issue.dart';

import 'package:roeya/features/auth/presentation/manager/auth_cubit.dart';

extension AuthStrings on AppLocalizations {
  String authIssueText(AuthIssue issue) => switch (issue) {
    AuthIssue.invalidEmail => invalidEmail,
    AuthIssue.invalidCredentials => invalidCredentials,
    AuthIssue.emailInUse => emailInUse,
    AuthIssue.weakPassword => weakPassword,
    AuthIssue.disabled => disabledAccount,
    AuthIssue.network => networkError,
    AuthIssue.rateLimited => tooManyAttempts,
    AuthIssue.providerUnavailable => providerUnavailable,
    AuthIssue.recaptcha => recaptchaError,
    AuthIssue.smsUnavailable => smsUnavailable,
    AuthIssue.invalidPhone => invalidPhone,
    AuthIssue.invalidCode => invalidCode,
    AuthIssue.expiredCode => expiredCode,
    AuthIssue.sessionLost => authError,
    AuthIssue.unknown => unknownError,
  };

  String? inputIssueText(AuthInputIssue? issue) => switch (issue) {
    null => null,
    AuthInputIssue.required => requiredField,
    AuthInputIssue.email => invalidEmail,
    AuthInputIssue.passwordLength => weakPassword,
    AuthInputIssue.passwordMismatch => passwordMismatch,
    AuthInputIssue.phone => invalidPhone,
    AuthInputIssue.code => invalidCode,
  };

  String noticeText(AuthNotice notice) => switch (notice) {
    AuthNotice.resetSent => resetSent,
    AuthNotice.verificationSent => verificationSent,
    AuthNotice.verificationPending => verificationPending,
  };
}
