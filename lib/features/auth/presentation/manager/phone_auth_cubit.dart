import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'package:roeya/features/auth/data/repos/auth_repo.dart';
import 'package:roeya/features/auth/domain/entities/auth_issue.dart';

part 'phone_auth_state.dart';

@injectable
class PhoneAuthCubit extends Cubit<PhoneAuthState> {
  PhoneAuthCubit(this._repository) : super(const PhoneAuthState());
  final AuthRepository _repository;
  String? _phone;
  String? _verificationId;
  int? _resendToken;
  int _attempt = 0;
  Timer? _deadline;
  Timer? _resendCooldown;
  bool _finishing = false;
  bool _authenticated = false;
  bool _canResend = false;

  static String normalizePhone(String input) =>
      _asciiDigits(input).trim().replaceAll(RegExp(r'[\s()-]'), '');
  static bool validPhone(String input) =>
      RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(normalizePhone(input));
  static bool validCode(String input) =>
      RegExp(r'^\d{6}$').hasMatch(_asciiDigits(input.trim()));

  static String _asciiDigits(String input) => String.fromCharCodes(
    input.runes.map(
      (rune) => switch (rune) {
        >= 0x660 && <= 0x669 => rune - 0x660 + 48,
        >= 0x6F0 && <= 0x6F9 => rune - 0x6F0 + 48,
        _ => rune,
      },
    ),
  );

  Future<void> send(String input, {bool resend = false}) async {
    if (isClosed ||
        state.busy ||
        _authenticated ||
        (resend && !state.canResend)) {
      return;
    }
    final phone = resend ? _phone ?? input : normalizePhone(input);
    if (!validPhone(phone)) {
      emit(const PhoneAuthState(issue: AuthIssue.invalidPhone));
      return;
    }
    _phone = phone;
    final attempt = ++_attempt;
    _deadline?.cancel();
    _resendCooldown?.cancel();
    _canResend = false;
    emit(PhoneAuthState(requesting: true, codeSent: _verificationId != null));
    _deadline = Timer(const Duration(seconds: 75), () {
      if (!_active(attempt) || !state.requesting) return;
      ++_attempt;
      _failed(AuthIssue.smsUnavailable);
    });
    try {
      await _repository.requestPhoneCode(
        phone: phone,
        resendToken: resend ? _resendToken : null,
        onCodeSent: (id, token) {
          if (!_active(attempt)) return;
          _resendToken = token;
          _acceptCode(id);
        },
        onTimeout: (id) {
          if (_active(attempt) && (_verificationId != id || state.requesting)) {
            _acceptCode(id);
          }
        },
        onAutoVerified: (signIn) {
          if (_active(attempt)) unawaited(_verify(signIn));
        },
        onFailure: (issue) {
          if (_active(attempt) && !_finishing) {
            ++_attempt;
            _failed(issue);
          }
        },
      );
    } catch (error) {
      if (_active(attempt) && !_finishing) {
        ++_attempt;
        _failed(error is AuthIssue ? error : AuthIssue.unknown);
      }
    }
  }

  bool _active(int attempt) =>
      !isClosed && !_authenticated && _attempt == attempt;

  void _acceptCode(String id) {
    _deadline?.cancel();
    _verificationId = id;
    emit(PhoneAuthState(verifying: _finishing, codeSent: true));
    _startCooldown();
  }

  void _startCooldown() {
    _resendCooldown?.cancel();
    _resendCooldown = Timer(const Duration(seconds: 30), () {
      if (isClosed || _authenticated) return;
      _canResend = true;
      emit(
        PhoneAuthState(
          codeSent: true,
          verifying: _finishing,
          canResend: true,
          issue: state.issue,
        ),
      );
    });
  }

  Future<void> verify(String input) async {
    final id = _verificationId;
    if (id == null || !validCode(input) || state.busy) return;
    await _verify(
      () => _repository.verifyPhoneCode(id, _asciiDigits(input.trim())),
    );
  }

  Future<void> _verify(Future<void> Function() signIn) async {
    if (isClosed || _finishing || _authenticated) return;
    _finishing = true;
    _deadline?.cancel();
    emit(PhoneAuthState(verifying: true, codeSent: _verificationId != null));
    try {
      await signIn();
      _authenticated = true;
      _resendCooldown?.cancel();
    } catch (error) {
      _finishing = false;
      if (!isClosed) _failed(error is AuthIssue ? error : AuthIssue.unknown);
    }
  }

  void _failed(AuthIssue issue) {
    _deadline?.cancel();
    if (_verificationId != null &&
        !_canResend &&
        _resendCooldown?.isActive != true) {
      _startCooldown();
    }
    emit(
      PhoneAuthState(
        codeSent: _verificationId != null,
        canResend: _canResend,
        issue: issue,
      ),
    );
  }

  void changeNumber() {
    if (state.busy) return;
    ++_attempt;
    _deadline?.cancel();
    _resendCooldown?.cancel();
    _phone = null;
    _verificationId = null;
    _resendToken = null;
    _canResend = false;
    emit(const PhoneAuthState());
  }

  @override
  Future<void> close() {
    ++_attempt;
    _deadline?.cancel();
    _resendCooldown?.cancel();
    return super.close();
  }
}
