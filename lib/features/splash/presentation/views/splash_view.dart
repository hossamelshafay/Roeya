import '../widgets/splash_blueprint_painter.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_controls.dart';
import '../../../../core/widgets/studio_motion.dart';

import 'package:roeya/features/auth/presentation/manager/session_cubit.dart';

class SplashView extends StatefulWidget {
  const SplashView({super.key, this.session, this.onComplete});

  final SessionCubit? session;
  final VoidCallback? onComplete;

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(seconds: 5);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _duration,
  )..addStatusListener(_onStatusChanged);
  bool _started = false;
  bool _completed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _startIfNeeded();
  }

  void _startIfNeeded() {
    if (_started) return;
    _started = true;
    final alreadyRevealed = widget.session?.state.splashRevealed ?? false;
    if (alreadyRevealed) {
      _controller.value = 1;
      _complete();
    } else if (StudioMotion.enabled(context)) {
      _controller.forward();
    } else {
      _controller.value = 1;
      _complete();
    }
  }

  void _onStatusChanged(AnimationStatus status) {
    if (status == AnimationStatus.completed) _complete();
  }

  void _complete() {
    if (_completed) return;
    _completed = true;
    widget.session?.revealSplash();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onComplete?.call();
    });
  }

  @override
  void dispose() {
    _controller
      ..removeStatusListener(_onStatusChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: StudioColors.night,
      body: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              painter: SplashBlueprintPainter(_controller),
              isComplex: true,
              willChange: true,
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(StudioSpace.xl),
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    final logoReveal = splashInterval(
                      _controller.value,
                      .30,
                      .90,
                      Curves.easeInOutCubic,
                    );
                    final completed = _controller.isCompleted;
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Opacity(
                          opacity: logoReveal,
                          child: SizedBox(
                            width: 184,
                            child: ClipRect(
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                widthFactor: logoReveal,
                                child: const StudioLogo(width: 184),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: StudioSpace.l),
                        Opacity(
                          opacity: logoReveal,
                          child: Text(
                            strings.appName,
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  color: StudioColors.champagne,
                                  letterSpacing:
                                      Directionality.of(context) ==
                                          TextDirection.rtl
                                      ? 0
                                      : 6,
                                ),
                          ),
                        ),
                        const SizedBox(height: StudioSpace.xs),
                        Opacity(
                          opacity: logoReveal,
                          child: Text(
                            strings.studioTagline,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: StudioColors.ivory),
                          ),
                        ),
                        if (widget.session != null)
                          BlocBuilder<SessionCubit, SessionState>(
                            bloc: widget.session,
                            builder: (context, state) {
                              if (state.status != SessionStatus.error ||
                                  !completed) {
                                return const SizedBox.shrink();
                              }
                              return Column(
                                children: [
                                  const SizedBox(height: StudioSpace.m),
                                  Text(
                                    strings.authError,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: StudioColors.ivory,
                                    ),
                                  ),
                                  const SizedBox(height: StudioSpace.s),
                                  StudioButton(
                                    label: strings.retryLabel,
                                    gold: true,
                                    onPressed: widget.session!.retry,
                                  ),
                                ],
                              );
                            },
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
