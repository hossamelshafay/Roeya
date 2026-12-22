import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../widgets/delete_account_warning.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_controls.dart';
import '../../../../core/widgets/studio_motion.dart';
import '../../../auth/domain/entities/auth_account.dart';
import '../../data/repos/account_repo.dart';
import '../manager/account_action_cubit.dart';

class DeleteAccountView extends StatefulWidget {
  const DeleteAccountView({
    super.key,
    required this.account,
    required this.createActions,
  });

  final AuthAccount account;
  final AccountActionCubit Function() createActions;

  @override
  State<DeleteAccountView> createState() => _DeleteAccountViewState();
}

class _DeleteAccountViewState extends State<DeleteAccountView> {
  final _password = TextEditingController();
  final _code = TextEditingController();
  bool _confirmed = false;
  AccountActionCubit? _actions;
  StreamSubscription<AccountActionState>? _subscription;
  AccountActionState get _state =>
      _actions?.state ?? const AccountActionState();
  bool get _busy => _state.busy;
  bool get _sendingCode => _state.sending;
  String? get _verificationId => _state.verificationId;
  AccountReauthentication? get _phoneCredential => _state.automatic;
  String? get _error => _state.error == null ? null : _errorText(_state.error!);

  AccountActionCubit _actionsForPage() {
    if (_actions case final existing?) return existing;
    final actions = _actions = widget.createActions();
    _subscription = actions.stream.listen((state) {
      if (!mounted) return;
      setState(() {});
      if (state.saved) context.go(AppRoutes.auth);
    });
    return actions;
  }

  bool get _isPhoneAccount =>
      widget.account.email == null && widget.account.phone != null;

  bool get _canDelete {
    if (!_confirmed || _busy) return false;
    if (_isPhoneAccount) {
      return _phoneCredential != null ||
          _verificationId != null && _code.text.trim().isNotEmpty;
    }
    return _password.text.isNotEmpty;
  }

  @override
  void initState() {
    super.initState();
    _password.addListener(_refreshInputState);
    _code.addListener(_refreshInputState);
  }

  @override
  void dispose() {
    _password
      ..removeListener(_refreshInputState)
      ..dispose();
    _code
      ..removeListener(_refreshInputState)
      ..dispose();
    _subscription?.cancel();
    _actions?.close();
    super.dispose();
  }

  void _refreshInputState() {
    if (!mounted || _busy) return;
    setState(() => _actions?.clearError());
  }

  Future<void> _sendPhoneCode() async {
    final phone = widget.account.phone;
    if (phone != null) await _actionsForPage().requestCode(phone);
  }

  Future<void> _delete() async {
    if (!_canDelete) return;
    FocusManager.instance.primaryFocus?.unfocus();
    await _actionsForPage().delete(
      widget.account.uid,
      password: _password.text,
      smsCode: _isPhoneAccount ? _code.text.trim() : null,
    );
  }

  String _errorText(String code) {
    final strings = AppLocalizations.of(context);
    return switch (code) {
      'wrong-password' ||
      'invalid-credential' ||
      'invalid-login-credentials' => strings.deleteAccountWrongPassword,
      'invalid-verification-code' ||
      'missing-verification-code' ||
      'session-expired' ||
      'code-expired' => strings.deleteAccountInvalidCode,
      'requires-recent-login' => strings.deleteAccountRecentLogin,
      'network-request-failed' => strings.deleteAccountNetworkError,
      'too-many-requests' => strings.deleteAccountRateLimited,
      _ => strings.deleteAccountError,
    };
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = StudioColors.of(context);
    final errorColor = Theme.of(context).colorScheme.error;
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: Text(strings.deleteAccountTitle)),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom + StudioSpace.l,
            ),
            child: StudioContent(
              maxWidth: StudioSpace.formWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const DeleteAccountWarning(),
                  StudioReveal(
                    order: 2,
                    child: StudioCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            strings.deleteAccountConfirmTitle,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: StudioSpace.xs),
                          Text(
                            _isPhoneAccount
                                ? strings.deleteAccountPhoneHelp
                                : strings.deleteAccountPasswordHelp,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: colors.muted),
                          ),
                          if (_isPhoneAccount) ...[
                            const SizedBox(height: StudioSpace.m),
                            OutlinedButton.icon(
                              onPressed: _busy || _sendingCode
                                  ? null
                                  : _sendPhoneCode,
                              icon: _sendingCode
                                  ? const SizedBox.square(
                                      dimension: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.sms_outlined),
                              label: Text(
                                _verificationId == null
                                    ? strings.deleteAccountSendCode
                                    : strings.deleteAccountResendCode,
                              ),
                            ),
                            if (_verificationId != null) ...[
                              const SizedBox(height: StudioSpace.xs),
                              Text(
                                strings.deleteAccountCodeSent,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: colors.muted),
                              ),
                              const SizedBox(height: StudioSpace.xs),
                              TextField(
                                controller: _code,
                                enabled: !_busy,
                                keyboardType: TextInputType.number,
                                textDirection: TextDirection.ltr,
                                autofillHints: const [
                                  AutofillHints.oneTimeCode,
                                ],
                                decoration: InputDecoration(
                                  labelText: strings.deleteAccountCodeLabel,
                                  prefixIcon: const Icon(
                                    Icons.password_outlined,
                                  ),
                                ),
                              ),
                            ],
                            if (_phoneCredential != null) ...[
                              const SizedBox(height: StudioSpace.s),
                              Text(
                                strings.deleteAccountPhoneVerified,
                                style: TextStyle(color: colors.blue),
                              ),
                            ],
                          ] else ...[
                            const SizedBox(height: StudioSpace.m),
                            TextField(
                              controller: _password,
                              enabled: !_busy,
                              obscureText: true,
                              textDirection: TextDirection.ltr,
                              autofillHints: const [AutofillHints.password],
                              decoration: InputDecoration(
                                labelText: strings.deleteAccountPasswordLabel,
                                prefixIcon: const Icon(Icons.lock_outline),
                              ),
                            ),
                          ],
                          const SizedBox(height: StudioSpace.m),
                          CheckboxListTile(
                            value: _confirmed,
                            onChanged: _busy
                                ? null
                                : (value) => setState(
                                    () => _confirmed = value ?? false,
                                  ),
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(strings.deleteAccountConfirmation),
                          ),
                          AnimatedSwitcher(
                            duration: StudioMotion.duration(
                              context,
                              StudioMotion.quick,
                            ),
                            child: _error == null
                                ? const SizedBox.shrink(
                                    key: ValueKey('no-delete-error'),
                                  )
                                : Padding(
                                    key: const ValueKey('delete-error'),
                                    padding: const EdgeInsets.only(
                                      bottom: StudioSpace.s,
                                    ),
                                    child: Semantics(
                                      liveRegion: true,
                                      child: Text(
                                        _error!,
                                        style: TextStyle(color: errorColor),
                                      ),
                                    ),
                                  ),
                          ),
                          FilledButton(
                            onPressed: _canDelete ? _delete : null,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(
                                double.infinity,
                                StudioSpace.tapTarget,
                              ),
                              backgroundColor: errorColor,
                              foregroundColor: Theme.of(context)
                                  .colorScheme
                                  .onError,
                            ),
                            child: _busy
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(strings.deleteAccountButton),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
