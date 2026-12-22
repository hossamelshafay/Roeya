import 'package:flutter_test/flutter_test.dart';
import 'package:roeya/core/routing/app_routes.dart';
import 'package:roeya/app/routing/entry_policy.dart';
import 'package:roeya/features/auth/domain/entities/auth_account.dart';
import 'package:roeya/features/auth/presentation/manager/phone_auth_cubit.dart';
import 'package:roeya/features/auth/presentation/manager/session_cubit.dart';

void main() {
  const signedOut = SessionState(SessionStatus.ready, splashRevealed: true);
  const waiting = SessionState(
    SessionStatus.ready,
    splashRevealed: true,
    account: AuthAccount(
      uid: 'unverified',
      email: 'test@example.org',
      emailVerified: false,
    ),
  );
  const verified = SessionState(
    SessionStatus.ready,
    splashRevealed: true,
    account: AuthAccount(
      uid: 'verified',
      email: 'test@example.org',
      emailVerified: true,
    ),
  );
  const phone = SessionState(
    SessionStatus.ready,
    splashRevealed: true,
    account: AuthAccount(
      uid: 'phone',
      phone: '+201234567890',
      emailVerified: false,
    ),
  );

  test(
    'session loading takes precedence over deep links and skips onboarding',
    () {
      expect(
        studioRedirect(
          path: AppRoutes.profile,
          session: const SessionState(SessionStatus.loading),
          phoneEnabled: false,
        ),
        AppRoutes.splash,
      );
      expect(
        studioRedirect(
          path: AppRoutes.onboarding,
          session: verified,
          phoneEnabled: false,
        ),
        AppRoutes.home,
      );
      expect(
        studioRedirect(
          path: AppRoutes.onboarding,
          session: signedOut,
          phoneEnabled: false,
        ),
        AppRoutes.auth,
      );
    },
  );

  test('verified and phone accounts may open protected routes', () {
    for (final session in [verified, phone]) {
      expect(
        studioRedirect(
          path: AppRoutes.home,
          session: session,
          phoneEnabled: true,
        ),
        isNull,
      );
    }
    expect(
      studioRedirect(
        path: AppRoutes.home,
        session: waiting,
        phoneEnabled: true,
      ),
      AppRoutes.verifyEmail,
    );
  });

  test('phone routes are gated by verified deployment configuration', () {
    expect(
      studioRedirect(
        path: AppRoutes.phone,
        session: signedOut,
        phoneEnabled: false,
      ),
      AppRoutes.auth,
    );
    expect(
      studioRedirect(
        path: AppRoutes.phone,
        session: signedOut,
        phoneEnabled: true,
      ),
      isNull,
    );
  });

  test(
    'phone and SMS inputs support Arabic digits with a strict country prefix',
    () {
      expect(
        PhoneAuthCubit.normalizePhone('+٢٠ ١٢٣-٤٥٦-٧٨٩٠'),
        '+201234567890',
      );
      expect(PhoneAuthCubit.validPhone('01234567890'), isFalse);
      expect(PhoneAuthCubit.validCode('١٢٣٤٥٦'), isTrue);
      expect(PhoneAuthCubit.validCode('11a456'), isFalse);
    },
  );
}
