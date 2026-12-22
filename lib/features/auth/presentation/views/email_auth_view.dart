import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/feature_flags.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_controls.dart';

import 'package:roeya/features/auth/presentation/manager/auth_cubit.dart';

import '../widgets/auth_frame.dart';
import '../widgets/auth_strings.dart';

enum EmailAuthMode { login, signUp, reset }

class EmailAuthView extends StatefulWidget {
  const EmailAuthView({super.key, required this.mode});
  final EmailAuthMode mode;

  @override
  State<EmailAuthView> createState() => _EmailAuthViewState();
}

class _EmailAuthViewState extends State<EmailAuthView> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  final _name = TextEditingController();

  void _submit(BuildContext context) {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final cubit = context.read<AuthCubit>();
    switch (widget.mode) {
      case EmailAuthMode.login:
        cubit.signIn(_email.text, _password.text);
      case EmailAuthMode.signUp:
        cubit.signUp(_name.text, _email.text, _password.text);
      case EmailAuthMode.reset:
        cubit.reset(_email.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final login = widget.mode == EmailAuthMode.login;
    final signUp = widget.mode == EmailAuthMode.signUp;
    final reset = widget.mode == EmailAuthMode.reset;
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        final submitLabel = login
            ? strings.login
            : signUp
            ? strings.register
            : strings.sendReset;
        return AuthFrame(
          title: login
              ? strings.login
              : signUp
              ? strings.register
              : strings.resetTitle,
          description: login
              ? strings.authWelcome
              : signUp
              ? strings.authRegisterBody
              : strings.resetBody,
          back: login || state.busy ? null : () => context.go(AppRoutes.auth),
          child: AutofillGroup(
            child: Form(
              key: _form,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (state.issue != null)
                    AuthFeedback(message: strings.authIssueText(state.issue!)),
                  if (state.notice != null)
                    AuthFeedback(
                      message: strings.noticeText(state.notice!),
                      error: false,
                    ),
                  if (signUp) ...[
                    StudioField(
                      controller: _name,
                      label: strings.nameLabel,
                      leadingIcon: Icons.person_outline,
                      enabled: !state.busy,
                      autofill: const [AutofillHints.name],
                      validator: (value) =>
                          strings.inputIssueText(AuthCubit.nameIssue(value)),
                    ),
                    const SizedBox(height: StudioSpace.s),
                  ],
                  StudioField(
                    controller: _email,
                    label: strings.emailLabel,
                    leadingIcon: Icons.mail_outline,
                    enabled: !state.busy,
                    ltr: true,
                    keyboard: TextInputType.emailAddress,
                    autofill: [
                      login ? AutofillHints.username : AutofillHints.email,
                    ],
                    validator: (value) =>
                        strings.inputIssueText(AuthCubit.emailIssue(value)),
                    onSubmitted: reset ? (_) => _submit(context) : null,
                  ),
                  if (!reset) ...[
                    const SizedBox(height: StudioSpace.s),
                    StudioField(
                      controller: _password,
                      label: strings.passwordLabel,
                      leadingIcon: Icons.lock_outline,
                      ltr: true,
                      secret: true,
                      visibilityLabel: strings.passwordVisibility,
                      enabled: !state.busy,
                      autofill: [
                        signUp
                            ? AutofillHints.newPassword
                            : AutofillHints.password,
                      ],
                      validator: (value) => strings.inputIssueText(
                        AuthCubit.passwordIssue(value, creating: signUp),
                      ),
                      onSubmitted: login ? (_) => _submit(context) : null,
                    ),
                  ],
                  if (signUp) ...[
                    const SizedBox(height: StudioSpace.s),
                    StudioField(
                      controller: _confirmation,
                      label: strings.confirmPassword,
                      leadingIcon: Icons.lock_reset_outlined,
                      ltr: true,
                      secret: true,
                      visibilityLabel: strings.passwordVisibility,
                      enabled: !state.busy,
                      validator: (value) => strings.inputIssueText(
                        AuthCubit.confirmationIssue(value, _password.text),
                      ),
                      onSubmitted: (_) => _submit(context),
                    ),
                  ],
                  if (login)
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        onPressed: state.busy
                            ? null
                            : () => context.go(AppRoutes.forgotPassword),
                        child: Text(strings.forgotPassword),
                      ),
                    )
                  else
                    const SizedBox(height: StudioSpace.m),
                  StudioButton(
                    label: submitLabel,
                    busy: state.busy,
                    onPressed: () => _submit(context),
                    icon: Icons.arrow_forward,
                  ),
                  const SizedBox(height: StudioSpace.xs),
                  if (login) ...[
                    TextButton(
                      onPressed: state.busy
                          ? null
                          : () => context.go(AppRoutes.signUp),
                      child: Text(strings.register),
                    ),
                    if (FeatureFlags.phoneAuth)
                      TextButton(
                        onPressed: state.busy
                            ? null
                            : () => context.go(AppRoutes.phone),
                        child: Text(strings.phoneLogin),
                      ),
                  ] else
                    TextButton(
                      onPressed: state.busy
                          ? null
                          : () => context.go(AppRoutes.auth),
                      child: Text(strings.login),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    _name.dispose();
    super.dispose();
  }
}
