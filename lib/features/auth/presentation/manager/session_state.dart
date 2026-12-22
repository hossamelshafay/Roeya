import '../../domain/entities/auth_account.dart';

enum SessionStatus { loading, ready, error }

class SessionState {
  const SessionState(this.status, {this.account, this.splashRevealed = false});
  final SessionStatus status;
  final AuthAccount? account;
  final bool splashRevealed;
}
