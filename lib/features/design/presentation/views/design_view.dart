import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failure_localization.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_controls.dart';
import '../../../../core/widgets/studio_motion.dart';
import '../../domain/entities/design_input.dart';

import 'package:roeya/features/design/presentation/manager/design_cubit.dart';

import '../widgets/design_fields.dart';
import '../widgets/design_generation_experience.dart';
import '../widgets/design_result_panel.dart';
import '../widgets/design_studio_options.dart';

class DesignView extends StatelessWidget {
  const DesignView({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final cubit = context.read<DesignCubit>();
    return SafeArea(
      bottom: false,
      child: BlocBuilder<DesignCubit, DesignState>(
        builder: (context, state) => SingleChildScrollView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom,
          ),
          key: ValueKey((state.step, state.generating, state.result != null)),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: StudioContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  state.result != null && !state.generating
                      ? strings.designResult
                      : strings.designTitle,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: StudioSpace.s),
                if (state.failure != null || state.feedback != null) ...[
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      state.feedback != null
                          ? _feedback(strings, state.feedback!)
                          : state.failure!.localizedMessage(strings),
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  const SizedBox(height: StudioSpace.s),
                ],
                if (state.generating) ...[
                  DesignGenerationExperience(
                    input: state.input,
                    key: const ValueKey('design-generation'),
                  ),
                  const SizedBox(height: StudioSpace.m),
                  StudioButton(
                    label: strings.cancelLabel,
                    onPressed: cubit.cancel,
                    outlined: true,
                  ),
                ] else if (state.result != null) ...[
                  StudioButton(
                    label: strings.editDesign,
                    onPressed: state.mediaBusy ? null : cubit.back,
                    outlined: true,
                  ),
                  const SizedBox(height: StudioSpace.s),
                  DesignResultPanel(state: state, cubit: cubit),
                ] else ...[
                  LinearProgressIndicator(
                    value: (state.step.index + 1) / DesignStep.values.length,
                  ),
                  const SizedBox(height: StudioSpace.m),
                  Text(
                    _heading(strings, state.step),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: StudioSpace.s),
                  StudioReveal(
                    key: ValueKey(state.step),
                    child: switch (state.step) {
                      DesignStep.type => DesignTypeChoices(
                        input: state.input,
                        cubit: cubit,
                      ),
                      DesignStep.images => DesignImageChoices(
                        state: state,
                        cubit: cubit,
                      ),
                      _ => DesignFields(state: state, cubit: cubit),
                    },
                  ),
                  const SizedBox(height: StudioSpace.s),
                  if (state.step == DesignStep.details)
                    ExpansionTile(
                      title: Text(strings.designReview),
                      children: [_Review(input: state.input)],
                    ),
                  StudioButton(
                    label: state.step == DesignStep.details
                        ? strings.generateDesign
                        : strings.continueLabel,
                    icon: Icons.arrow_forward,
                    onPressed: state.mediaBusy
                        ? null
                        : () {
                            FocusScope.of(context).unfocus();
                            cubit.generateOrContinue(
                              language: Localizations.localeOf(context)
                                  .languageCode,
                            );
                          },
                  ),
                  if (state.step != DesignStep.type)
                    TextButton(
                      onPressed: state.mediaBusy ? null : cubit.back,
                      child: Text(strings.backLabel),
                    ),
                  if (state.step == DesignStep.images)
                    TextButton(
                      onPressed: state.mediaBusy ? null : cubit.skipImages,
                      child: Text(
                        Directionality.of(context) == TextDirection.rtl
                            ? 'تخطي الصور'
                            : 'Skip this step',
                      ),
                    ),
                  if (state.step == DesignStep.style)
                    TextButton(
                      onPressed: state.mediaBusy ? null : cubit.skipStyle,
                      child: Text(
                        Directionality.of(context) == TextDirection.rtl
                            ? 'تخطي النمط'
                            : 'Skip style',
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _heading(AppLocalizations strings, DesignStep step) => switch (step) {
    DesignStep.type => strings.projectTypeLabel,
    DesignStep.images => strings.designImages,
    DesignStep.style => strings.designStyle,
    DesignStep.details => strings.designDetails,
  };

  String _feedback(AppLocalizations strings, DesignFeedback feedback) =>
      switch (feedback) {
        DesignFeedback.incomplete => strings.designValidation,
        DesignFeedback.invalidImage => strings.invalidUpload,
        DesignFeedback.mediaError => strings.mediaError,
        DesignFeedback.saved => strings.designExported,
        DesignFeedback.cancelled => strings.designWaitCancelled,
        DesignFeedback.missingReferences =>
          strings.localeName == 'ar'
              ? 'تعذر استعادة بعض الصور المرجعية. أعد رفعها قبل إنشاء التصميم.'
              : 'Some saved references could not be restored. Upload them again before generating.',
      };
}

class _Review extends StatelessWidget {
  const _Review({required this.input});
  final DesignInput input;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return StudioCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (input.type case final type?) Text(projectLabel(strings, type)),
          Text(
            input.text(DesignField.name) ?? '',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(input.text(DesignField.space) ?? ''),
          Text(
            input.text(DesignField.customStyle) ??
                designStyleLabel(strings, input.style),
          ),
          for (final role in input.images.keys) Text(roleLabel(strings, role)),
          if (input.text(DesignField.requirements) case final notes?)
            Text(notes),
          if (input.text(DesignField.mood) case final mood?) Text(mood),
          if (input.palette.isNotEmpty)
            Wrap(
              spacing: StudioSpace.xxs,
              children: [
                for (final hex in input.palette)
                  CircleAvatar(radius: 8, backgroundColor: studioSwatch(hex)),
              ],
            ),
        ],
      ),
    );
  }
}
