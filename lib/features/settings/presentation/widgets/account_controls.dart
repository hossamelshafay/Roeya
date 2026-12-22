import 'package:material_ui/material_ui.dart';

import 'package:roeya/core/theme/app_theme.dart';
import 'package:roeya/core/widgets/studio_controls.dart';
import 'package:roeya/core/widgets/studio_motion.dart';
import 'package:roeya/features/auth/domain/entities/auth_account.dart';

import '../../data/repos/account_repo.dart';
import '../manager/account_action_cubit.dart';

import 'package:roeya/features/settings/presentation/views/account_edit_page.dart';
import 'package:roeya/features/settings/presentation/views/delete_account_view.dart';

class AccountControls extends StatelessWidget {
  const AccountControls({
    super.key,
    required this.account,
    required this.createActions,
  });

  final AuthAccount account;
  final AccountActionCubit Function() createActions;

  @override
  Widget build(BuildContext context) {
    final ar = Directionality.of(context) == TextDirection.rtl;
    final items = <(AccountAction, String, IconData)>[
      (
        AccountAction.name,
        ar ? 'تعديل الاسم' : 'Edit display name',
        Icons.edit_outlined,
      ),
      if (account.email != null) ...[
        (
          AccountAction.email,
          ar ? 'تغيير البريد الإلكتروني' : 'Change email address',
          Icons.alternate_email_rounded,
        ),
        (
          AccountAction.password,
          ar ? 'تغيير كلمة المرور' : 'Change password',
          Icons.lock_outline_rounded,
        ),
      ],
      (
        AccountAction.delete,
        ar ? 'حذف الحساب' : 'Delete account',
        Icons.delete_outline_rounded,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(
            start: StudioSpace.xs,
            bottom: StudioSpace.xs,
          ),
          child: Text(
            ar ? 'الخصوصية والأمان' : 'Privacy and security',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        StudioCard(
          child: Column(
            children: [
              for (var index = 0; index < items.length; index++) ...[
                if (index > 0)
                  Divider(height: 1, color: StudioColors.of(context).line),
                _AccountControlTile(
                  action: items[index].$1,
                  label: items[index].$2,
                  icon: items[index].$3,
                  account: account,
                  createActions: createActions,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _AccountControlTile extends StatelessWidget {
  const _AccountControlTile({
    required this.action,
    required this.label,
    required this.icon,
    required this.account,
    required this.createActions,
  });

  final AccountAction action;
  final String label;
  final IconData icon;
  final AuthAccount account;
  final AccountActionCubit Function() createActions;

  @override
  Widget build(BuildContext context) {
    final ar = Directionality.of(context) == TextDirection.rtl;
    final colors = StudioColors.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: StudioSpace.xs),
      leading: DecoratedBox(
        decoration: BoxDecoration(
          color: action == AccountAction.delete
              ? Theme.of(context).colorScheme.error.withValues(alpha: .08)
              : colors.sunken,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Icon(
            icon,
            size: 19,
            color: action == AccountAction.delete
                ? Theme.of(context).colorScheme.error
                : colors.ink,
          ),
        ),
      ),
      title: Text(label, style: Theme.of(context).textTheme.bodyLarge),
      trailing: Icon(
        ar ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
        color: colors.muted,
      ),
      onTap: () async {
        if (action == AccountAction.delete) {
          await Navigator.of(context, rootNavigator: true).push<void>(
            PageRouteBuilder<void>(
              pageBuilder: (_, _, _) => DeleteAccountView(
                account: account,
                createActions: createActions,
              ),
              transitionDuration: StudioMotion.duration(
                context,
                StudioMotion.reveal,
              ),
              reverseTransitionDuration: StudioMotion.duration(
                context,
                StudioMotion.quick,
              ),
              transitionsBuilder: (context, animation, _, child) =>
                  FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position:
                          Tween<Offset>(
                            begin: Offset(ar ? -.045 : .045, 0),
                            end: Offset.zero,
                          ).animate(
                            CurvedAnimation(
                              parent: animation,
                              curve: StudioMotion.ease,
                            ),
                          ),
                      child: child,
                    ),
                  ),
            ),
          );
          return;
        }

        final page = switch (action) {
          AccountAction.name => EditNamePage(
            account: account,
            createActions: createActions,
          ),
          AccountAction.email => ChangeEmailPage(
            account: account,
            createActions: createActions,
          ),
          AccountAction.password => ChangePasswordPage(
            account: account,
            createActions: createActions,
          ),
          AccountAction.delete => throw StateError('Handled above'),
        };
        await Navigator.of(context, rootNavigator: true).push<void>(
          PageRouteBuilder<void>(
            pageBuilder: (_, _, _) => page,
            transitionDuration: StudioMotion.duration(
              context,
              StudioMotion.reveal,
            ),
            reverseTransitionDuration: StudioMotion.duration(
              context,
              StudioMotion.quick,
            ),
            transitionsBuilder: (context, animation, _, child) =>
                FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position:
                        Tween<Offset>(
                          begin: Offset(ar ? -.045 : .045, 0),
                          end: Offset.zero,
                        ).animate(
                          CurvedAnimation(
                            parent: animation,
                            curve: StudioMotion.ease,
                          ),
                        ),
                    child: child,
                  ),
                ),
          ),
        );
      },
    );
  }
}
