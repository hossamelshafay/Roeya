part of 'account_action_cubit.dart';

final class AccountActionState extends Equatable {
  const AccountActionState({
    this.busy = false,
    this.saved = false,
    this.sending = false,
    this.error,
    this.verificationId,
    this.resendToken,
    this.automatic,
  });

  final bool busy;
  final bool saved;
  final bool sending;
  final String? error;
  final String? verificationId;
  final int? resendToken;
  final AccountReauthentication? automatic;

  AccountActionState withStatus({
    bool busy = false,
    bool saved = false,
    bool? sending,
    String? error,
  }) => AccountActionState(
    busy: busy,
    saved: saved,
    sending: sending ?? this.sending,
    error: error,
    verificationId: verificationId,
    resendToken: resendToken,
    automatic: automatic,
  );

  @override
  List<Object?> get props => [
    busy,
    saved,
    sending,
    error,
    verificationId,
    resendToken,
    automatic,
  ];
}
