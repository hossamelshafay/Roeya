import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_motion.dart';

import 'package:roeya/features/auth/presentation/manager/session_cubit.dart';

import '../widgets/home_feature_carousel.dart';
import '../widgets/home_header.dart';

import '../widgets/ai_interior_design_card.dart';
import '../widgets/home_feature_card.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key, required this.session});

  final SessionCubit session;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final featureColors = StudioColors.of(context);

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        child: StudioReveal(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: StudioSpace.contentWidth,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  StudioSpace.gutter,
                  StudioSpace.xs,
                  StudioSpace.gutter,
                  StudioSpace.gutter,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    HomeHeader(session: session),
                    SizedBox(
                      width: double.infinity,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          strings.homeHeading,
                          maxLines: 1,
                          softWrap: false,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontSize: 15),
                        ),
                      ),
                    ),
                    const SizedBox(height: StudioSpace.xs),
                    const StudioReveal(order: 1, child: HomeFeatureCarousel()),
                    const SizedBox(height: StudioSpace.l),
                    StudioReveal(
                      order: 2,
                      child: AiInteriorDesignCard(
                        title: strings.homeAiDesignTitle,
                        description: strings.homeAiDesignBody,
                        action: strings.homeAiDesignAction,
                        beforeLabel: strings.homeBeforeLabel,
                        afterLabel: strings.homeAfterLabel,
                        onTap: () => context.go(AppRoutes.aiDesign),
                      ),
                    ),
                    const SizedBox(height: StudioSpace.l),
                    SizedBox(
                      height: 174,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: HomeFeatureCard(
                              title: strings.furnitureTitle,
                              icon: Icons.chair_outlined,
                              background:
                                  featureColors.furnitureFeatureBackground,
                              iconColor: featureColors.furnitureFeatureIcon,
                              order: 3,
                              onTap: () =>
                                  context.go(AppRoutes.furnitureEstimator),
                            ),
                          ),
                          const SizedBox(width: StudioSpace.s),
                          Expanded(
                            child: HomeFeatureCard(
                              title: strings.homeVisualSearchTitle,
                              icon: Icons.image_search_outlined,
                              background:
                                  featureColors.visualSearchFeatureBackground,
                              iconColor: featureColors.visualSearchFeatureIcon,
                              order: 4,
                              onTap: () =>
                                  context.push(AppRoutes.furnitureVisualSearch),
                            ),
                          ),
                          const SizedBox(width: StudioSpace.s),
                          Expanded(
                            child: HomeFeatureCard(
                              title: strings.styleTitle,
                              icon: Icons.layers_outlined,
                              background:
                                  featureColors.classificationFeatureBackground,
                              iconColor:
                                  featureColors.classificationFeatureIcon,
                              order: 5,
                              onTap: () =>
                                  context.go(AppRoutes.styleClassification),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
