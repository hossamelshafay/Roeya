import '../manager/account_action_cubit.dart';
import '../manager/server_check_cubit.dart';
import '../widgets/server_check.dart';
import '../../../profile/presentation/views/profile_view.dart';

import 'package:roeya/features/auth/presentation/manager/session_cubit.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_controls.dart';

import 'package:roeya/features/settings/presentation/manager/app_settings_cubit.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({
    super.key,
    this.session,
    this.createAccountActions,
    this.createServerCheck,
  });
  final SessionCubit? session;
  final AccountActionCubit Function()? createAccountActions;
  final ServerCheckCubit Function()? createServerCheck;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final settings = context.read<AppSettingsCubit>();
    return Scaffold(
      body: SafeArea(
        top: true,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom,
          ),
          child: BlocBuilder<AppSettingsCubit, AppSettingsState>(
            builder: (context, state) => StudioContent(
              maxWidth: StudioSpace.formWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    strings.settings,
                    key: const ValueKey('settings-scroll-header'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: StudioSpace.m),
                  if ((session, createAccountActions) case (
                    final current?,
                    final actions?,
                  )) ...[
                    ProfileView(
                      session: current,
                      createAccountActions: actions,
                    ),
                    const SizedBox(height: StudioSpace.m),
                  ],
                  if (state.failure != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: StudioSpace.m),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(strings.cacheError),
                      ),
                    ),
                  StudioCard(
                    child: _Choices(
                      title: strings.languageLabel,
                      choices: [
                        StudioChoice(
                          label: 'English',
                          selected: !state.isArabic,
                          onSelected: (_) =>
                              settings.setLocale(const Locale('en')),
                        ),
                        StudioChoice(
                          label: 'العربية',
                          selected: state.isArabic,
                          onSelected: (_) =>
                              settings.setLocale(const Locale('ar')),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: StudioSpace.m),
                  StudioCard(
                    child: _Choices(
                      title: strings.themeLabel,
                      choices: [
                        for (final (mode, label) in [
                          (ThemeMode.light, strings.lightLabel),
                          (ThemeMode.dark, strings.darkLabel),
                          (ThemeMode.system, strings.systemLabel),
                        ])
                          StudioChoice(
                            label: label,
                            selected: mode == state.themeMode,
                            onSelected: (_) => settings.setThemeMode(mode),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: StudioSpace.m),
                  ServerCheck(create: createServerCheck),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Choices extends StatelessWidget {
  const _Choices({required this.title, required this.choices});
  final String title;
  final List<Widget> choices;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: StudioSpace.s),
      Wrap(
        spacing: StudioSpace.xs,
        runSpacing: StudioSpace.xs,
        children: choices,
      ),
    ],
  );
}
