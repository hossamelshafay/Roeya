import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/studio_assets.dart';
import '../../../../core/widgets/studio_image.dart';
import '../../../../core/widgets/studio_controls.dart';
import '../../domain/entities/design_input.dart';

import 'package:roeya/features/design/presentation/manager/design_cubit.dart';

String projectLabel(AppLocalizations strings, ProjectType type) =>
    switch (type) {
      ProjectType.residential => strings.residential,
      ProjectType.commercial => strings.commercial,
      ProjectType.administrative => strings.administrative,
      ProjectType.hospitality => strings.hospitality,
    };

String designStyleLabel(AppLocalizations strings, String? style) =>
    switch (style) {
      'Modern' => strings.modernStyle,
      'Neoclassic' => strings.classicStyle,
      'Japandi' => strings.japandiStyle,
      'Bohemian' => strings.localeName.startsWith('ar') ? 'بوهيمي' : 'Bohemian',
      'Traditional' => strings.classifiedTraditional,
      'Transitional' =>
        strings.localeName.startsWith('ar') ? 'انتقالي' : 'Transitional',
      'Scandinavian' => strings.scandiStyle,
      'Industrial' => strings.industrialStyle,
      'Coastal' => strings.classifiedCoastal,
      'Mediterranean' => strings.mediterraneanStyle,
      'Contemporary' => strings.contemporaryStyle,
      'Other' => strings.customStyleLabel,
      _ => strings.noDesignStyle,
    };

String roleLabel(AppLocalizations strings, DesignImageRole role) =>
    switch (role) {
      DesignImageRole.space => strings.spacePhoto,
      DesignImageRole.reference => strings.referencePhoto,
      DesignImageRole.logo => strings.brandLogo,
    };

const studioPalettes = [
  ['#EFE6D8', '#C9B79C', '#1E2C4A', '#C8A464', '#F7F1E8'],
  ['#E9DFCF', '#A88566', '#CBB79A', '#8A5A3B', '#6E7A56'],
  ['#E4E8DD', '#B9A88E', '#8E9F86', '#EADCC4', '#5B6B53'],
  ['#F1E3D3', '#B88A6A', '#C0643F', '#E8C9A6', '#6B3A26'],
  ['#EDEDEB', '#8F8C88', '#2B2B2B', '#BDBAB4', '#F7F7F5'],
  ['#F3E7D3', '#D6BC95', '#E8D6B8', '#A07A52', '#5C4A3A'],
  ['#F4ECEA', '#D9C7BA', '#C9D6DF', '#E7C6C1', '#B8C4A9'],
];

Color studioSwatch(String hex) =>
    Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));

class DesignTypeChoices extends StatelessWidget {
  const DesignTypeChoices({
    super.key,
    required this.input,
    required this.cubit,
  });
  final DesignInput input;
  final DesignCubit cubit;
  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    const covers = [
      StudioAssets.living,
      'ROEYA-ui/src/assets/cafe.jpg',
      'ROEYA-ui/src/assets/office.jpg',
      StudioAssets.hotel,
    ];
    return Column(
      children: [
        for (final type in ProjectType.values)
          Padding(
            padding: const EdgeInsets.only(bottom: StudioSpace.xs),
            child: StudioCard(
              selected: input.type == type,
              onTap: () => cubit.selectType(type),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(StudioSpace.xs),
                    child: StudioImage.asset(
                      covers[type.index],
                      width: 62,
                      height: 46,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    ),
                  ),
                  const SizedBox(width: StudioSpace.s),
                  Expanded(child: Text(projectLabel(strings, type))),
                  Icon(
                    input.type == type
                        ? Icons.check_circle_outline
                        : Icons.radio_button_unchecked,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class DesignImageChoices extends StatelessWidget {
  const DesignImageChoices({
    super.key,
    required this.state,
    required this.cubit,
  });
  final DesignState state;
  final DesignCubit cubit;
  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final roles = state.input.type == ProjectType.residential
        ? const [DesignImageRole.space, DesignImageRole.reference]
        : DesignImageRole.values;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(strings.designUploadHelp),
        const SizedBox(height: StudioSpace.s),
        for (final role in roles)
          Padding(
            padding: const EdgeInsets.only(bottom: StudioSpace.xs),
            child: StudioCard(
              onTap: state.mediaBusy ? null : () => cubit.pick(role),
              child: Row(
                children: [
                  if (state.input.images[role] case final image?)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(StudioSpace.xs),
                      child: StudioImage.memory(
                        image.bytes,
                        width: 58,
                        height: 48,
                        fit: BoxFit.cover,
                        cacheWidth: 144,
                        errorBuilder: (_, _, _) =>
                            const Icon(Icons.broken_image_outlined),
                        excludeFromSemantics: true,
                      ),
                    )
                  else
                    const Icon(Icons.add_photo_alternate_outlined, size: 26),
                  const SizedBox(width: StudioSpace.s),
                  Expanded(child: Text(roleLabel(strings, role))),
                  if (state.input.images.containsKey(role))
                    IconButton(
                      tooltip: strings.removePhoto,
                      icon: const Icon(Icons.close),
                      onPressed: state.mediaBusy
                          ? null
                          : () => cubit.remove(role),
                    )
                  else
                    const Icon(Icons.add),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
