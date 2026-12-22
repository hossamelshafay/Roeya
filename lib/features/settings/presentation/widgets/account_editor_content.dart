import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_controls.dart';
import '../../../../core/widgets/studio_motion.dart';

import 'account_editor_feedback.dart';

class AccountEditorContent extends StatelessWidget {
  const AccountEditorContent({
    super.key,
    required this.form,
    required this.icon,
    required this.title,
    required this.description,
    required this.accountEmail,
    required this.current,
    required this.value,
    required this.confirm,
    required this.password,
    required this.email,
    required this.enabled,
    required this.error,
    required this.saveLabel,
    required this.visibilityLabel,
    required this.currentValidator,
    required this.valueValidator,
    required this.confirmationValidator,
    required this.onSave,
  });

  final GlobalKey<FormState> form;
  final IconData icon;
  final String title, description, saveLabel, visibilityLabel;
  final String? accountEmail, error;
  final TextEditingController current, value, confirm;
  final bool password, email, enabled;
  final String? Function(String?)? currentValidator;
  final String? Function(String?)? valueValidator;
  final String? Function(String?)? confirmationValidator;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final colors = StudioColors.of(context);
    final theme = Theme.of(context);
    final ar = Directionality.of(context) == TextDirection.rtl;
    final eyebrow = ar ? 'إعدادات الحساب' : 'Account settings';
    final currentLabel = ar ? 'كلمة المرور الحالية' : 'Current password';
    final valueLabel = password
        ? (ar ? 'كلمة المرور الجديدة' : 'New password')
        : email
        ? (ar ? 'البريد الإلكتروني الجديد' : 'New email address')
        : (ar ? 'الاسم الظاهر' : 'Display name');

    return AutofillGroup(
      child: Form(
        key: form,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StudioReveal(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    eyebrow.toUpperCase(),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.gold,
                      fontWeight: FontWeight.w700,
                      letterSpacing: ar ? 0 : 1.2,
                    ),
                  ),
                  const SizedBox(height: StudioSpace.s),
                  Row(
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.sunken,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: colors.line),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(17),
                          child: Icon(icon, size: 28, color: colors.ink),
                        ),
                      ),
                      const SizedBox(width: StudioSpace.m),
                      Expanded(
                        child: Text(
                          title,
                          style: theme.textTheme.headlineLarge,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: StudioSpace.s),
                  Text(
                    description,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: colors.muted,
                      height: 1.5,
                    ),
                  ),
                  if (accountEmail != null) ...[
                    const SizedBox(height: StudioSpace.s),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: StudioSpace.m,
                        vertical: StudioSpace.s,
                      ),
                      decoration: BoxDecoration(
                        color: colors.sunken.withValues(alpha: .58),
                        borderRadius: BorderRadius.circular(
                          StudioSpace.pillRadius,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.verified_user_outlined,
                            size: 17,
                            color: colors.muted,
                          ),
                          const SizedBox(width: StudioSpace.xs),
                          Expanded(
                            child: Text(
                              accountEmail!,
                              textDirection: TextDirection.ltr,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: StudioSpace.xl),
            StudioCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (currentValidator != null) ...[
                    StudioField(
                      controller: current,
                      label: currentLabel,
                      leadingIcon: Icons.lock_person_outlined,
                      secret: true,
                      ltr: true,
                      enabled: enabled,
                      autofill: const [AutofillHints.password],
                      visibilityLabel: visibilityLabel,
                      validator: currentValidator,
                    ),
                    const SizedBox(height: StudioSpace.m),
                  ],
                  StudioField(
                    controller: value,
                    label: valueLabel,
                    leadingIcon: password
                        ? Icons.lock_reset_outlined
                        : email
                        ? Icons.mail_outline_rounded
                        : Icons.person_outline_rounded,
                    secret: password,
                    ltr: email || password,
                    keyboard: email
                        ? TextInputType.emailAddress
                        : TextInputType.text,
                    enabled: enabled,
                    autofill: [
                      password
                          ? AutofillHints.newPassword
                          : email
                          ? AutofillHints.email
                          : AutofillHints.name,
                    ],
                    visibilityLabel: visibilityLabel,
                    validator: valueValidator,
                    onSubmitted: (_) => onSave(),
                  ),
                  if (confirmationValidator != null) ...[
                    const SizedBox(height: StudioSpace.m),
                    StudioField(
                      controller: confirm,
                      label: ar
                          ? 'تأكيد كلمة المرور الجديدة'
                          : 'Confirm new password',
                      leadingIcon: Icons.lock_outline_rounded,
                      secret: true,
                      ltr: true,
                      enabled: enabled,
                      autofill: const [AutofillHints.newPassword],
                      visibilityLabel: visibilityLabel,
                      validator: confirmationValidator,
                      onSubmitted: (_) => onSave(),
                    ),
                  ],
                ],
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: StudioSpace.m),
              AccountEditorError(message: error!, error: true),
            ],
            const SizedBox(height: StudioSpace.xl),
            StudioButton(
              label: saveLabel,
              busy: !enabled,
              onPressed: enabled ? onSave : null,
              icon: Icons.arrow_forward_rounded,
            ),
          ],
        ),
      ),
    );
  }
}
