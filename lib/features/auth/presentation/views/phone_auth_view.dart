import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_controls.dart';

import 'package:roeya/features/auth/presentation/manager/phone_auth_cubit.dart';

import '../widgets/auth_frame.dart';
import '../widgets/auth_strings.dart';

class PhoneAuthView extends StatefulWidget {
  const PhoneAuthView({super.key});

  @override
  State<PhoneAuthView> createState() => _PhoneAuthViewState();
}

class _PhoneAuthViewState extends State<PhoneAuthView> {
  final _form = GlobalKey<FormState>();
  final _number = TextEditingController();
  final _code = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final cubit = context.read<PhoneAuthCubit>();
    return BlocBuilder<PhoneAuthCubit, PhoneAuthState>(
      builder: (context, state) {
        void submit() {
          if (state.busy || !_form.currentState!.validate()) return;
          FocusScope.of(context).unfocus();
          if (state.codeSent) {
            cubit.verify(_code.text);
          } else {
            cubit.send(_number.text);
          }
        }

        return PopScope(
          canPop: !state.busy,
          child: AuthFrame(
            title: state.codeSent ? strings.otpTitle : strings.phoneLogin,
            description: state.codeSent ? strings.otpBody : strings.phoneBody,
            back: state.busy ? null : () => context.go(AppRoutes.auth),
            child: AutofillGroup(
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (state.issue != null)
                      AuthFeedback(
                        message: strings.authIssueText(state.issue!),
                      ),
                    if (state.codeSent)
                      StudioField(
                        key: const ValueKey('smsCode'),
                        controller: _code,
                        label: strings.otpLabel,
                        ltr: true,
                        enabled: !state.busy,
                        keyboard: TextInputType.number,
                        autofill: const [AutofillHints.oneTimeCode],
                        validator: (value) =>
                            PhoneAuthCubit.validCode(value ?? '')
                            ? null
                            : strings.invalidCode,
                        onSubmitted: (_) => submit(),
                      )
                    else
                      StudioField(
                        key: const ValueKey('phoneNumber'),
                        controller: _number,
                        label: strings.phoneLabel,
                        ltr: true,
                        enabled: !state.busy,
                        keyboard: TextInputType.phone,
                        autofill: const [AutofillHints.telephoneNumber],
                        validator: (value) =>
                            PhoneAuthCubit.validPhone(value ?? '')
                            ? null
                            : strings.invalidPhone,
                        onSubmitted: (_) => submit(),
                      ),
                    const SizedBox(height: StudioSpace.m),
                    StudioButton(
                      label: state.codeSent
                          ? strings.verifyCode
                          : strings.sendCode,
                      busy: state.busy,
                      gold: true,
                      onPressed: submit,
                    ),
                    if (state.codeSent)
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          TextButton(
                            onPressed: state.busy || !state.canResend
                                ? null
                                : () {
                                    _code.clear();
                                    cubit.send(_number.text, resend: true);
                                  },
                            child: Text(strings.resendCode),
                          ),
                          TextButton(
                            onPressed: state.busy
                                ? null
                                : () {
                                    _code.clear();
                                    cubit.changeNumber();
                                  },
                            child: Text(strings.changeNumber),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _number.dispose();
    _code.dispose();
    super.dispose();
  }
}
