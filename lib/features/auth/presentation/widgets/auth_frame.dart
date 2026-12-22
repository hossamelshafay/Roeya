import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/studio_assets.dart';
import '../../../../core/widgets/studio_image.dart';
import '../../../../core/widgets/studio_controls.dart';
import '../../../../core/widgets/studio_motion.dart';

class AuthFrame extends StatelessWidget {
  const AuthFrame({
    super.key,
    required this.title,
    required this.description,
    required this.child,
    this.back,
  });
  final String title, description;
  final Widget child;
  final VoidCallback? back;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = StudioColors.of(context);
    final strings = AppLocalizations.of(context);
    final compact =
        MediaQuery.viewInsetsOf(context).bottom > 0 ||
        MediaQuery.sizeOf(context).height < 650;
    OutlineInputBorder line(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(StudioSpace.s),
      borderSide: BorderSide(color: color),
    );
    return Scaffold(
      body: GestureDetector(
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: StudioContent(
              maxWidth: StudioSpace.formWidth,
              child: Theme(
                data: theme.copyWith(
                  inputDecorationTheme: theme.inputDecorationTheme.copyWith(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: StudioSpace.m,
                      vertical: StudioSpace.s,
                    ),
                    enabledBorder: line(Colors.transparent),
                    focusedBorder: line(colors.gold),
                    errorBorder: line(theme.colorScheme.error),
                    focusedErrorBorder: line(theme.colorScheme.error),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        if (back != null)
                          IconButton(
                            tooltip: strings.backLabel,
                            onPressed: back,
                            icon: const Icon(Icons.arrow_back),
                          ),
                        const StudioLogo(width: 64, fit: BoxFit.contain),
                        const Spacer(),
                        Flexible(
                          child: Text(
                            strings.studio,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colors.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    AnimatedSize(
                      duration: StudioMotion.duration(
                        context,
                        StudioMotion.quick,
                      ),
                      alignment: Alignment.topCenter,
                      child: compact
                          ? const SizedBox(height: StudioSpace.m)
                          : Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: StudioSpace.m,
                              ),
                              child: StudioReveal(
                                child: ClipRRect(
                                  borderRadius:
                                      const BorderRadiusDirectional.only(
                                        topStart: Radius.circular(64),
                                        topEnd: Radius.circular(12),
                                        bottomStart: Radius.circular(12),
                                        bottomEnd: Radius.circular(40),
                                      ),
                                  child: SizedBox(
                                    height: 132,
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        StudioImage.asset(
                                          StudioAssets.classic,
                                          fit: BoxFit.cover,
                                          alignment: Alignment.center,
                                          excludeFromSemantics: true,
                                        ),
                                        DecoratedBox(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              begin: Alignment.bottomCenter,
                                              end: Alignment.topCenter,
                                              colors: [
                                                StudioColors.navy.withValues(
                                                  alpha: .42,
                                                ),
                                                Colors.transparent,
                                              ],
                                            ),
                                          ),
                                        ),
                                        PositionedDirectional(
                                          bottom: 16,
                                          start: 20,
                                          child: Container(
                                            width: 42,
                                            height: 2,
                                            color: StudioColors.champagne,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                    ),
                    StudioReveal(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(width: 26, height: 2, color: colors.gold),
                          const SizedBox(height: StudioSpace.xs),
                          Text(title, style: theme.textTheme.headlineMedium),
                          const SizedBox(height: StudioSpace.xxs),
                          Text(
                            description,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: StudioSpace.m),
                    StudioReveal(order: 1, child: child),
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

class AuthFeedback extends StatelessWidget {
  const AuthFeedback({super.key, required this.message, this.error = true});
  final String message;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = error
        ? theme.colorScheme.error
        : StudioColors.of(context).ink;
    return Padding(
      padding: const EdgeInsets.only(bottom: StudioSpace.s),
      child: Semantics(
        liveRegion: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color.withValues(alpha: .07),
            borderRadius: BorderRadius.circular(StudioSpace.xs),
          ),
          child: Padding(
            padding: const EdgeInsets.all(StudioSpace.s),
            child: Row(
              children: [
                Icon(
                  error ? Icons.info_outline : Icons.check_circle_outline,
                  color: color,
                  size: 18,
                ),
                const SizedBox(width: StudioSpace.xs),
                Expanded(
                  child: Text(
                    message,
                    style: theme.textTheme.bodySmall?.copyWith(color: color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
