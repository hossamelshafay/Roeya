import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_controls.dart';
import '../../../../core/widgets/studio_feedback.dart';
import '../../../../core/widgets/studio_image.dart';
import '../../../../core/widgets/studio_motion.dart';
import '../../domain/entities/design_result.dart';

import 'package:roeya/features/design/presentation/manager/design_cubit.dart';
import 'package:roeya/features/projects/presentation/widgets/save_design_button.dart';

import 'design_image_reveal.dart';
import 'design_studio_options.dart';

class DesignResultPanel extends StatelessWidget {
  const DesignResultPanel({
    super.key,
    required this.state,
    required this.cubit,
  });
  final DesignState state;
  final DesignCubit cubit;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final result = state.result!;
    final image = result.image;
    final title = Theme.of(context).textTheme.titleLarge;
    final feedback = switch (result.status) {
      DesignImageStatus.ready => null,
      DesignImageStatus.unavailable => strings.renderUnavailable,
      DesignImageStatus.denied => strings.renderDenied,
      DesignImageStatus.quota => strings.renderQuota,
      DesignImageStatus.invalid => strings.renderInvalid,
      DesignImageStatus.failed => strings.renderFailed,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SaveDesignButton(input: state.input, result: result),
        if (feedback != null)
          StudioCard(
            child: StudioStateBlock(
              status: StudioStatus.error,
              title: feedback,
            ),
          ),
        if (image != null) ...[
          GestureDetector(
            onTap: () => _zoom(
              context,
              StudioImage.memory(image.bytes, fit: BoxFit.contain),
            ),
            child: DesignImageReveal(
              image: image,
              semanticLabel: strings.designResult,
            ),
          ),
          const SizedBox(height: StudioSpace.xs),
          Wrap(
            spacing: StudioSpace.xs,
            children: [
              TextButton.icon(
                onPressed: () => _zoom(
                  context,
                  StudioImage.memory(image.bytes, fit: BoxFit.contain),
                ),
                icon: const Icon(Icons.zoom_in),
                label: Text(strings.zoomDesign),
              ),
              TextButton.icon(
                onPressed: state.mediaBusy ? null : () => cubit.export(),
                icon: const Icon(Icons.download_outlined),
                label: Text(strings.downloadDesign),
              ),
              TextButton.icon(
                onPressed: state.mediaBusy
                    ? null
                    : () => cubit.export(share: true),
                icon: const Icon(Icons.share_outlined),
                label: Text(strings.shareDesign),
              ),
              TextButton.icon(
                onPressed: state.mediaBusy
                    ? null
                    : () => cubit.export(pdf: true),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(strings.exportPdf),
              ),
            ],
          ),
        ],
        if (result.conceptAvailable) ...[
          const SizedBox(height: StudioSpace.m),
          Text(strings.designConcept, style: title),
          if (result.fallbackConcept) Text(strings.fallbackConcept),
          if (result.direction.isNotEmpty)
            Text(
              result.direction,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          if (result.mood.isNotEmpty) Text(result.mood),
          if (result.summary.isNotEmpty && result.summary != result.brief)
            Text(result.summary),
          if (result.brief.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: StudioSpace.xs),
              child: Text(result.brief),
            ),
          if (result.palette.isNotEmpty)
            Wrap(
              spacing: StudioSpace.xs,
              children: [
                for (final (name, hex) in result.palette)
                  Chip(
                    avatar: CircleAvatar(backgroundColor: studioSwatch(hex)),
                    label: Text(name.isEmpty ? hex : name),
                  ),
              ],
            ),
          for (final (label, values) in [
            (strings.designMaterials, result.materials),
            (strings.designFurniture, result.furniture),
            (strings.designLighting, result.lighting),
            (strings.designLayout, result.layout),
            (
              Directionality.of(context) == TextDirection.rtl
                  ? 'نصائح التنفيذ'
                  : 'Implementation advice',
              result.implementation,
            ),
          ])
            if (values.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: StudioSpace.m),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: title),
                    for (final value in values)
                      Padding(
                        padding: const EdgeInsets.only(top: StudioSpace.xxs),
                        child: Text(value),
                      ),
                  ],
                ),
              ),
        ],
        if (result.prompt.isNotEmpty)
          ExpansionTile(
            title: Text(
              Directionality.of(context) == TextDirection.rtl
                  ? 'وصف الصورة'
                  : 'Image prompt',
            ),
            children: [
              SelectableText(result.prompt),
              if (result.negativePrompt.isNotEmpty)
                SelectableText(result.negativePrompt),
              TextButton.icon(
                icon: const Icon(Icons.copy),
                label: Text(
                  Directionality.of(context) == TextDirection.rtl
                      ? 'نسخ الوصف'
                      : 'Copy prompt',
                ),
                onPressed: () =>
                    Clipboard.setData(ClipboardData(text: result.prompt)),
              ),
            ],
          ),
        const SizedBox(height: StudioSpace.m),
        StudioButton(
          label: strings.regenerate,
          outlined: true,
          onPressed: state.mediaBusy
              ? null
              : () async {
                  final confirmed = await showStudioConfirmation(
                    context,
                    title: strings.regenerate,
                    body: strings.regenerateBody,
                    cancel: strings.cancelLabel,
                    confirm: strings.regenerate,
                  );
                  if (confirmed && context.mounted) {
                    cubit.generate(
                      language: Localizations.localeOf(context).languageCode,
                    );
                  }
                },
        ),
      ],
    );
  }

  Future<void> _zoom(BuildContext context, Widget image) => showDialog<void>(
    context: context,
    animationStyle: StudioMotion.enabled(context)
        ? const AnimationStyle(
            duration: StudioMotion.quick,
            reverseDuration: StudioMotion.quick,
          )
        : AnimationStyle.noAnimation,
    builder: (context) {
      final strings = AppLocalizations.of(context);
      return Dialog.fullscreen(
        backgroundColor: StudioColors.night,
        child: SafeArea(
          child: Stack(
            fit: StackFit.expand,
            children: [
              InteractiveViewer(
                minScale: 1,
                maxScale: 4,
                child: Center(child: image),
              ),
              PositionedDirectional(
                top: 8,
                end: 8,
                child: IconButton(
                  color: StudioColors.ivory,
                  tooltip: strings.closeLabel,
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
