import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_controls.dart';
import '../../../../core/widgets/studio_skeleton.dart';
import '../../../auth/domain/entities/auth_account.dart';

import 'package:roeya/features/auth/presentation/manager/session_cubit.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.session});

  final SessionCubit session;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return BlocSelector<SessionCubit, SessionState, AuthAccount?>(
      bloc: session,
      selector: (state) => state.account,
      builder: (context, account) {
        final name = account?.displayName?.trim().isNotEmpty == true
            ? account!.displayName!.trim()
            : account?.email?.split('@').first ?? strings.appName;
        final imageUrl = account?.photoUrl?.trim();
        final colors = StudioColors.of(context);
        final text = Theme.of(context).textTheme;
        return SizedBox(
          key: const ValueKey('home-header'),
          width: double.infinity,
          height: 64,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: StudioSpace.gutter),
            child: Row(
              textDirection: TextDirection.ltr,
              children: [
                CircleAvatar(
                  key: const ValueKey('home-header-avatar'),
                  radius: 20,
                  backgroundColor: colors.sunken,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Icon(Icons.person_outline_rounded, color: colors.muted),
                      if (imageUrl != null && imageUrl.isNotEmpty)
                        ClipOval(
                          child: Image.network(
                            imageUrl,
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, progress) {
                              if (progress == null) return child;
                              return SkeletonShimmer(
                                borderRadius: BorderRadius.circular(
                                  StudioSpace.pillRadius,
                                ),
                                child: const SkeletonBox(
                                  width: 40,
                                  height: 40,
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(StudioSpace.pillRadius),
                                  ),
                                ),
                              );
                            },
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: StudioSpace.xs),
                Expanded(
                  child: Directionality(
                    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${strings.homeGreeting}${rtl ? '،' : ','}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(
                            color: colors.muted,
                            fontSize: 11,
                            height: 1.1,
                          ),
                        ),
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleSmall?.copyWith(
                            color: colors.ink,
                            fontWeight: FontWeight.w600,
                            height: 1.15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: StudioSpace.xs),
                Semantics(
                  label: strings.appName,
                  child: const StudioLogo(
                    key: ValueKey('home-header-logo'),
                    width: 82,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
