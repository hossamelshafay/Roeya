import 'package:flutter/services.dart';

import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_motion.dart';

class StudioNavigation extends StatelessWidget {
  const StudioNavigation({
    super.key,
    required this.location,
    required this.child,
  });
  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = StudioColors.of(context);
    const paths = [
      AppRoutes.home,
      AppRoutes.aiDesign,
      AppRoutes.furnitureEstimator,
      AppRoutes.savedDesigns,
      AppRoutes.settings,
    ];
    final index = paths.indexOf(location);
    final secondary =
        location == AppRoutes.settings ||
        location == AppRoutes.profile ||
        location == AppRoutes.furnitureVisualSearch;
    final showDock = index >= 0 && MediaQuery.viewInsetsOf(context).bottom == 0;
    final ar = Directionality.of(context) == TextDirection.rtl;
    final isHome = index == 0;
    final overlayStyle = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Theme.of(context).brightness == Brightness.light
          ? Brightness.dark
          : Brightness.light,
      statusBarBrightness: Theme.of(context).brightness,
    );
    final scaffold = Scaffold(
      extendBody: showDock,
      appBar: secondary || index >= 0
          ? null
          : AppBar(
              toolbarHeight: 56,
              backgroundColor: colors.background,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              shadowColor: Colors.transparent,
              systemOverlayStyle: overlayStyle,
              centerTitle: false,
              titleSpacing: StudioSpace.gutter,
              leading: index < 0
                  ? BackButton(
                      onPressed: () => context.canPop()
                          ? context.pop()
                          : context.go(AppRoutes.home),
                    )
                  : null,
            ),
      body: child,
      bottomNavigationBar: !showDock
          ? null
          : SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(24, 4, 24, 12),
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(38),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x2412203A),
                          blurRadius: 18,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(38),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: Colors.white.withValues(alpha: .46),
                            ),
                            borderRadius: BorderRadius.circular(38),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                colors.surface.withValues(alpha: .83),
                                colors.surface.withValues(alpha: .64),
                              ],
                            ),
                          ),
                          child: SizedBox(
                            height: 60,
                            child: Material(
                              color: Colors.transparent,
                              child: LayoutBuilder(
                                builder: (context, bounds) {
                                  final width = bounds.maxWidth / paths.length;
                                  final items = [
                                    (
                                      Icons.home_outlined,
                                      Icons.home,
                                      strings.home,
                                    ),
                                    (
                                      Icons.auto_awesome_outlined,
                                      Icons.auto_awesome,
                                      ar ? 'تصميم' : 'Design',
                                    ),
                                    (
                                      Icons.chair_outlined,
                                      Icons.chair,
                                      strings.furnitureShort,
                                    ),
                                    (
                                      Icons.bookmark_outline,
                                      Icons.bookmark,
                                      strings.saved,
                                    ),
                                    (
                                      Icons.settings_outlined,
                                      Icons.settings,
                                      strings.settings,
                                    ),
                                  ];
                                  return Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      AnimatedPositionedDirectional(
                                        start: index * width + 4,
                                        top: 7,
                                        bottom: 7,
                                        width: width - 8,
                                        duration: StudioMotion.duration(
                                          context,
                                          StudioMotion.quick,
                                        ),
                                        curve: StudioMotion.ease,
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            color: colors.gold.withValues(
                                              alpha: .23,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              32,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          for (var i = 0; i < items.length; i++)
                                            Expanded(
                                              child: Semantics(
                                                selected: i == index,
                                                child: IconButton(
                                                  tooltip: items[i].$3,
                                                  onPressed: () =>
                                                      context.go(paths[i]),
                                                  icon: AnimatedSwitcher(
                                                    duration:
                                                        StudioMotion.duration(
                                                          context,
                                                          const Duration(
                                                            milliseconds: 180,
                                                          ),
                                                        ),
                                                    child: Icon(
                                                      i == index
                                                          ? items[i].$2
                                                          : items[i].$1,
                                                      key: ValueKey(i == index),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
    return isHome
        ? AnnotatedRegion<SystemUiOverlayStyle>(
            value: overlayStyle,
            child: scaffold,
          )
        : scaffold;
  }
}
