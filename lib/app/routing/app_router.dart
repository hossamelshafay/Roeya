import 'package:roeya/features/furniture/presentation/manager/visual_search_cubit.dart';
import 'package:roeya/features/settings/presentation/manager/account_action_cubit.dart';
import 'package:roeya/features/settings/presentation/manager/server_check_cubit.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:get_it/get_it.dart';

import 'package:roeya/features/auth/presentation/manager/auth_cubit.dart';
import 'package:roeya/features/auth/presentation/manager/phone_auth_cubit.dart';
import 'package:roeya/features/auth/presentation/manager/session_cubit.dart';
import 'package:roeya/features/auth/presentation/views/email_auth_view.dart';
import 'package:roeya/features/auth/presentation/views/phone_auth_view.dart';
import 'package:roeya/features/auth/presentation/views/verify_email_view.dart';
import 'package:roeya/features/classification/presentation/manager/classification_cubit.dart';
import 'package:roeya/features/classification/presentation/views/classification_view.dart';
import 'package:roeya/features/home/presentation/views/home_view.dart';
import 'package:roeya/features/design/presentation/views/design_view.dart';
import 'package:roeya/features/design/presentation/manager/design_cubit.dart';
import 'package:roeya/features/furniture/presentation/views/furniture_view.dart';
import 'package:roeya/features/furniture/presentation/views/furniture_visual_search_view.dart';
import 'package:roeya/features/furniture/presentation/manager/furniture_cubit.dart';
import 'package:roeya/features/projects/presentation/manager/projects_cubit.dart';
import 'package:roeya/features/projects/presentation/views/saved_projects_view.dart';
import 'package:roeya/features/home/presentation/widgets/studio_navigation.dart';
import 'package:roeya/features/profile/presentation/manager/profile_cubit.dart';

import 'package:roeya/features/settings/presentation/views/settings_view.dart';
import 'package:roeya/features/splash/presentation/views/splash_view.dart';
import 'package:roeya/core/constants/feature_flags.dart';
import 'package:roeya/core/localization/app_localizations.dart';
import 'package:roeya/core/widgets/studio_controls.dart';
import 'package:roeya/core/widgets/studio_feedback.dart';
import 'package:roeya/core/widgets/studio_motion.dart';
import 'package:roeya/core/routing/app_routes.dart';
import 'package:roeya/app/routing/entry_policy.dart';

class AppRouter {
  AppRouter(this._session, this._dependencies) {
    _sessionChanges = _session.stream.listen((_) => _refresh.refresh());
  }

  final SessionCubit _session;
  final GetIt _dependencies;
  final _refresh = _RouteRefresh();
  late final StreamSubscription<SessionState> _sessionChanges;

  late final GoRouter config = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: _refresh,
    redirect: (_, state) => studioRedirect(
      path: state.uri.path,
      session: _session.state,
      phoneEnabled: FeatureFlags.phoneAuth,
    ),
    routes: [
      _route(AppRoutes.splash, () => SplashView(session: _session)),
      _email(AppRoutes.auth, EmailAuthMode.login),
      _email(AppRoutes.signUp, EmailAuthMode.signUp),
      _email(AppRoutes.forgotPassword, EmailAuthMode.reset),
      _route(
        AppRoutes.verifyEmail,
        () => _auth(VerifyEmailView(session: _session)),
      ),
      _route(
        AppRoutes.phone,
        () => BlocProvider(
          create: (_) => _dependencies<PhoneAuthCubit>(),
          child: const PhoneAuthView(),
        ),
      ),
      GoRoute(path: AppRoutes.profile, redirect: (_, _) => AppRoutes.settings),
      StatefulShellRoute.indexedStack(
        builder: (context, state, child) => MultiBlocProvider(
          key: ValueKey(_session.state.account?.uid),
          providers: [
            BlocProvider(create: (_) => _dependencies<ProjectsCubit>()..load()),
            BlocProvider(create: (_) => _dependencies<DesignCubit>()),
            BlocProvider(
              create: (_) => _dependencies<FurnitureCubit>()..load(),
            ),
          ],
          child: StudioNavigation(location: state.uri.path, child: child),
        ),
        branches: [
          for (final route in <RouteBase>[
            _route(AppRoutes.home, () => HomeView(session: _session)),
            _route(
              AppRoutes.styleClassification,
              () => BlocProvider(
                create: (_) => _dependencies<ClassificationCubit>(),
                child: const ClassificationView(),
              ),
            ),
            _route(
              AppRoutes.savedDesigns,
              () => SavedProjectsView(
                createDesign: _dependencies.get<DesignCubit>,
              ),
            ),

            _route(
              AppRoutes.settings,
              () => _auth(
                FeatureFlags.firestoreProfile
                    ? BlocProvider(
                        create: (_) => _dependencies<ProfileCubit>(),
                        child: _settings(),
                      )
                    : _settings(),
              ),
            ),
            _route(AppRoutes.aiDesign, () => const DesignView()),
            _route(AppRoutes.furnitureEstimator, () => const FurnitureView()),
            _route(
              AppRoutes.furnitureVisualSearch,
              () => FurnitureVisualSearchView(
                createSearch: _dependencies.get<VisualSearchCubit>,
              ),
            ),
          ])
            StatefulShellBranch(routes: [route]),
        ],
      ),
    ],
    errorBuilder: (context, state) {
      final strings = AppLocalizations.of(context);
      return Scaffold(
        body: SafeArea(
          child: StudioContent(
            child: StudioStateBlock(
              status: StudioStatus.error,
              title: strings.pageNotFound,
              action: StudioButton(
                label: strings.goHome,
                onPressed: () => context.go(AppRoutes.home),
              ),
            ),
          ),
        ),
      );
    },
  );

  SettingsView _settings() => SettingsView(
    session: _session,
    createAccountActions: _dependencies.get<AccountActionCubit>,
    createServerCheck: _dependencies.get<ServerCheckCubit>,
  );

  GoRoute _email(String path, EmailAuthMode mode) =>
      _route(path, () => _auth(EmailAuthView(mode: mode)));
  Widget _auth(Widget child) =>
      BlocProvider(create: (_) => _dependencies<AuthCubit>(), child: child);

  GoRoute _route(String path, Widget Function() child) => GoRoute(
    path: path,
    pageBuilder: (context, state) => CustomTransitionPage<void>(
      key: state.pageKey,
      child: child(),
      transitionDuration: StudioMotion.duration(context, StudioMotion.quick),
      reverseTransitionDuration: StudioMotion.duration(
        context,
        StudioMotion.quick,
      ),
      transitionsBuilder: (context, animation, secondary, child) {
        final direction = Directionality.of(context) == TextDirection.rtl
            ? -1.0
            : 1.0;
        final offset = Tween<Offset>(
          begin: Offset(direction * .025, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: StudioMotion.ease));
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: offset, child: child),
        );
      },
    ),
  );

  void dispose() {
    unawaited(_sessionChanges.cancel());
    config.dispose();
    _refresh.dispose();
  }
}

class _RouteRefresh extends ChangeNotifier {
  void refresh() => notifyListeners();
}
