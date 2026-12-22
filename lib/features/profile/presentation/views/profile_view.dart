import 'package:roeya/features/settings/presentation/widgets/account_controls.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/feature_flags.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_controls.dart';
import '../../../../core/widgets/studio_feedback.dart';

import 'package:roeya/features/auth/presentation/manager/auth_cubit.dart';
import 'package:roeya/features/auth/presentation/manager/session_cubit.dart';
import 'package:roeya/features/auth/domain/entities/auth_account.dart';

import '../../../auth/presentation/widgets/auth_frame.dart';
import '../../../auth/presentation/widgets/auth_strings.dart';

import 'package:roeya/features/profile/data/repos/profile_repo.dart';
import 'package:roeya/features/profile/presentation/manager/profile_cubit.dart';

import '../widgets/profile_skeleton.dart';

import 'package:roeya/features/settings/presentation/manager/account_action_cubit.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({
    super.key,
    required this.session,
    required this.createAccountActions,
  });
  final SessionCubit session;
  final AccountActionCubit Function() createAccountActions;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = StudioColors.of(context);
    final auth = context.read<AuthCubit>();
    return BlocSelector<
      SessionCubit,
      SessionState,
      (SessionStatus, AuthAccount?)
    >(
      bloc: session,
      selector: (state) => (state.status, state.account),
      builder: (context, selectedSession) {
        final (status, account) = selectedSession;
        if (status == SessionStatus.loading) {
          return const ProfileSkeleton();
        }
        if (status == SessionStatus.error) {
          return StudioStateBlock(
            status: StudioStatus.error,
            title: strings.networkError,
            action: StudioButton(
              label: strings.retryLabel,
              onPressed: session.retry,
            ),
          );
        }
        if (account == null) return const SizedBox.shrink();
        final label = account.displayName?.trim();
        return BlocBuilder<AuthCubit, AuthState>(
          builder: (context, state) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StudioCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      backgroundColor: colors.sunken,
                      foregroundColor: colors.ink,
                      radius: 25,
                      child: const Icon(Icons.person_outline),
                    ),
                    const SizedBox(height: StudioSpace.m),
                    if (label != null && label.isNotEmpty)
                      Text(
                        label,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    if (account.email ?? account.phone case final identifier?)
                      Text(identifier, textDirection: TextDirection.ltr),
                  ],
                ),
              ),
              const SizedBox(height: StudioSpace.m),
              AccountControls(
                account: account,
                createActions: createAccountActions,
              ),
              if (state.issue != null)
                AuthFeedback(message: strings.authIssueText(state.issue!)),
              if (FeatureFlags.firestoreProfile)
                BlocBuilder<ProfileCubit, ProfileState>(
                  builder: (context, profile) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (profile.result case final result?)
                        AuthFeedback(
                          message: switch (result) {
                            ProfileWriteResult.saved => strings.profileSaved,
                            ProfileWriteResult.forbidden =>
                              strings.profilePermission,
                            ProfileWriteResult.unavailable =>
                              strings.profileSyncError,
                          },
                          error: result != ProfileWriteResult.saved,
                        ),
                      StudioButton(
                        label: strings.profileSync,
                        busy: profile.saving,
                        onPressed: state.busy
                            ? null
                            : () => context.read<ProfileCubit>().save(account),
                      ),
                      const SizedBox(height: StudioSpace.s),
                    ],
                  ),
                ),
              StudioButton(
                label: strings.signOut,
                outlined: true,
                busy: state.busy,
                onPressed: () async {
                  final confirmed = await showStudioConfirmation(
                    context,
                    title: strings.signOut,
                    body: strings.signOutBody,
                    cancel: strings.cancelLabel,
                    confirm: strings.signOut,
                  );
                  if (confirmed && context.mounted) {
                    await auth.signOut();
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
