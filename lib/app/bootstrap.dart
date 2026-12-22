import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roeya/app/app.dart';
import 'package:roeya/core/constants/api_constants.dart';
import 'package:roeya/app/di/injection.dart';
import 'package:roeya/core/localization/app_localization_delegates.dart';
import 'package:roeya/core/localization/app_localizations.dart';
import 'package:roeya/app/routing/app_router.dart';
import 'package:roeya/core/services/firebase_service.dart';
import 'package:roeya/core/theme/app_theme.dart';
import 'package:roeya/core/widgets/startup_failure_app.dart';
import 'package:roeya/features/auth/presentation/manager/session_cubit.dart';
import 'package:roeya/features/settings/presentation/manager/app_settings_cubit.dart';
import 'package:roeya/features/splash/presentation/views/splash_view.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  final initialization = _initialize();
  runApp(_StartupBootstrap(initialization: initialization));
}

Future<void> _initialize() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
    throw UnsupportedError('ROEYA supports Android only.');
  }
  await FirebaseService.initialize();
  if (kDebugMode && !const bool.hasEnvironment('ROEYA_API_BASE_URL')) {
    try {
      const channel = MethodChannel('roeya/device');
      final emulator = await channel.invokeMethod<bool>('isEmulator');
      if (emulator != null) {
        ApiConstants.configureDebugDevice(emulator: emulator);
      }
    } on MissingPluginException {
      // Preserve the emulator default for older debug hosts.
    }
  }
  await configureDependencies();

  // Start authentication, preferences, and route-state restoration alongside
  // the splash artwork so the first destination is ready when the animation ends.
  sl<SessionCubit>();
  sl<AppSettingsCubit>();
  sl<AppRouter>();
}

class _StartupBootstrap extends StatefulWidget {
  const _StartupBootstrap({required this.initialization});

  final Future<void> initialization;

  @override
  State<_StartupBootstrap> createState() => _StartupBootstrapState();
}

class _StartupBootstrapState extends State<_StartupBootstrap> {
  bool _animationComplete = false;
  bool _initializationComplete = false;
  bool _failed = false;
  Widget? _application;

  @override
  void initState() {
    super.initState();
    unawaited(_waitForInitialization());
  }

  Future<void> _waitForInitialization() async {
    try {
      await widget.initialization;
    } catch (_) {
      if (mounted) setState(() => _failed = true);
      return;
    }
    if (!mounted) return;
    setState(() => _initializationComplete = true);
    _startApplicationIfReady();
  }

  void _onAnimationComplete() {
    if (!mounted || _animationComplete) return;
    setState(() => _animationComplete = true);
    _startApplicationIfReady();
  }

  void _startApplicationIfReady() {
    if (!_animationComplete || !_initializationComplete || _failed) return;
    sl<SessionCubit>().revealSplash();
    final router = sl<AppRouter>();
    setState(() {
      _application = RoeyaApp(settings: sl<AppSettingsCubit>(), router: router);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return const StartupFailureApp();
    if (_application case final application?) return application;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      localizationsDelegates: appLocalizationDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: SplashView(onComplete: _onAnimationComplete),
    );
  }
}
