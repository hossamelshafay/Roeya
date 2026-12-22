import 'package:roeya/core/localization/app_localization_delegates.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:roeya/core/localization/app_localizations.dart';
import 'package:roeya/app/routing/app_router.dart';
import 'package:roeya/core/theme/app_theme.dart';
import 'package:roeya/core/widgets/studio_motion.dart';
import 'package:roeya/core/widgets/studio_skeleton.dart';
import 'package:roeya/features/settings/presentation/manager/app_settings_cubit.dart';

class RoeyaApp extends StatelessWidget {
  const RoeyaApp({super.key, required this.settings, required this.router});

  final AppSettingsCubit settings;
  final AppRouter router;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .disableAnimations;
    return BlocProvider.value(
      value: settings,
      child: BlocBuilder<AppSettingsCubit, AppSettingsState>(
        buildWhen: (previous, current) =>
            previous.locale != current.locale ||
            previous.themeMode != current.themeMode,
        builder: (context, state) => MaterialApp.router(
          debugShowCheckedModeBanner: false,
          onGenerateTitle: (context) => AppLocalizations.of(context).appName,
          theme: AppTheme.forLocale(Brightness.light, arabic: state.isArabic),
          darkTheme: AppTheme.forLocale(
            Brightness.dark,
            arabic: state.isArabic,
          ),
          themeAnimationDuration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 280),
          themeAnimationCurve: Curves.easeInOutCubic,
          themeMode: state.themeMode,
          locale: state.locale,
          localizationsDelegates: appLocalizationDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router.config,
          builder: (context, child) => ScrollConfiguration(
            behavior: const StudioScrollBehavior(),
            child: StudioSkeletonScope(child: child ?? const SizedBox.shrink()),
          ),
        ),
      ),
    );
  }
}
