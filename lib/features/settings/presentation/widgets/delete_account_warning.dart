import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_controls.dart';
import '../../../../core/widgets/studio_motion.dart';

class DeleteAccountWarning extends StatelessWidget {
  const DeleteAccountWarning({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = StudioColors.of(context);
    final errorColor = Theme.of(context).colorScheme.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StudioReveal(
          child: StudioCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.delete_forever_outlined,
                  size: 30,
                  color: errorColor,
                ),
                const SizedBox(height: StudioSpace.s),
                Text(
                  strings.deleteAccountWarningTitle,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(color: errorColor),
                ),
                const SizedBox(height: StudioSpace.xs),
                Text(
                  strings.deleteAccountWarningBody,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: colors.muted),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: StudioSpace.m),
        StudioReveal(
          order: 1,
          child: StudioCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.deleteAccountDataTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: StudioSpace.s),
                _ConsequenceRow(
                  icon: Icons.person_outline_rounded,
                  text: strings.deleteAccountProfileData,
                ),
                _ConsequenceRow(
                  icon: Icons.folder_delete_outlined,
                  text: strings.deleteAccountProjectsData,
                ),
                _ConsequenceRow(
                  icon: Icons.image_outlined,
                  text: strings.deleteAccountImagesData,
                ),
                _ConsequenceRow(
                  icon: Icons.chair_outlined,
                  text: strings.deleteAccountPlannerData,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: StudioSpace.m),
      ],
    );
  }
}

class _ConsequenceRow extends StatelessWidget {
  const _ConsequenceRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = StudioColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: StudioSpace.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: colors.terra),
          const SizedBox(width: StudioSpace.s),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
