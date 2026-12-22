import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_controls.dart';

import 'package:roeya/features/auth/presentation/manager/auth_cubit.dart';
import 'package:roeya/features/auth/presentation/manager/session_cubit.dart';

import '../widgets/auth_frame.dart';
import '../widgets/auth_strings.dart';

class VerifyEmailView extends StatelessWidget {
  const VerifyEmailView({super.key, required this.session});
  final SessionCubit session;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final cubit = context.read<AuthCubit>();
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) => AuthFrame(
        title: strings.verifyTitle,
        description: strings.verifyBody,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (session.state.account?.email case final email?)
              Padding(
                padding: const EdgeInsets.only(bottom: StudioSpace.m),
                child: StudioCard(
                  child: Text(email, textDirection: TextDirection.ltr),
                ),
              ),
            if (state.issue != null)
              AuthFeedback(message: strings.authIssueText(state.issue!)),
            if (state.notice != null)
              AuthFeedback(
                message: strings.noticeText(state.notice!),
                error: state.notice == AuthNotice.verificationPending,
              ),
            StudioButton(
              label: strings.sendVerification,
              busy: state.busy,
              gold: true,
              onPressed: cubit.sendVerification,
              icon: Icons.mail_outline,
            ),
            const SizedBox(height: StudioSpace.xs),
            StudioButton(
              label: strings.checkVerification,
              outlined: true,
              onPressed: state.busy ? null : cubit.checkVerification,
            ),
            TextButton(
              onPressed: state.busy ? null : cubit.signOut,
              child: Text(strings.signOut),
            ),
          ],
        ),
      ),
    );
  }
}
