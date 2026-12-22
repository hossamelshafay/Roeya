import '../../../../core/widgets/studio_photo_picker.dart';
import '../../../../core/theme/studio_assets.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failure_localization.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_image.dart';
import '../../../../core/widgets/studio_controls.dart';

import 'package:roeya/features/classification/presentation/manager/classification_cubit.dart';

import '../widgets/classification_result_skeleton.dart';
import '../widgets/classifier_style_label.dart';

class ClassificationView extends StatelessWidget {
  const ClassificationView({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final cubit = context.read<ClassificationCubit>();
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: BlocBuilder<ClassificationCubit, ClassificationState>(
        builder: (context, state) => SingleChildScrollView(
          child: StudioContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(strings.styleTitle, style: text.headlineLarge),
                const SizedBox(height: StudioSpace.s),
                Text(strings.classificationUploadHelp),
                const SizedBox(height: StudioSpace.m),
                if (state.image case final image?) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(StudioSpace.cardRadius),
                    child: StudioImage.memory(
                      image.bytes,
                      height: 220,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.broken_image_outlined),
                    ),
                  ),
                  const SizedBox(height: StudioSpace.s),
                ],
                if (state.image == null)
                  StudioPhotoPicker(
                    asset: StudioAssets.japandi,
                    label: strings.chooseImage,
                    onTap: state.busy ? null : cubit.pick,
                  )
                else
                  StudioButton(
                    label: strings.chooseImage,
                    outlined: true,
                    icon: Icons.add_photo_alternate_outlined,
                    onPressed: state.busy ? null : cubit.pick,
                  ),
                const SizedBox(height: StudioSpace.xs),
                StudioButton(
                  label: strings.classifyImage,
                  busy: state.busy,
                  onPressed: state.image == null ? null : cubit.classify,
                ),
                if (state.busy)
                  TextButton(
                    onPressed: cubit.cancel,
                    child: Text(strings.cancelLabel),
                  ),
                if (state.analysisError != null ||
                    state.unavailable ||
                    state.invalidImage ||
                    state.failure != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: StudioSpace.s,
                    ),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        state.analysisError == 'STYLE_ANALYSIS_TIMEOUT'
                            ? strings.classificationTimeout
                            : state.analysisError == 'STYLE_ANALYSIS_QUOTA' ||
                                  state.analysisError == 'RATE_LIMITED'
                            ? strings.classificationQuota
                            : state.analysisError ==
                                      'STYLE_ANALYSIS_INVALID_RESPONSE' ||
                                  state.analysisError == 'STYLE_ANALYSIS_FAILED'
                            ? strings.classificationFailed
                            : state.unavailable
                            ? strings.classifierUnavailable
                            : state.invalidImage
                            ? strings.classificationInvalidImage
                            : state.failure!.localizedMessage(strings),
                      ),
                    ),
                  ),
                if (state.analyzing && state.prediction == null)
                  const ClassificationResultSkeleton(),
                if (state.prediction case final result?) ...[
                  const SizedBox(height: StudioSpace.m),
                  Text(
                    result.style == null
                        ? strings.classificationUnsupported
                        : classifierStyleLabel(strings, result.style!),
                    style: text.headlineSmall,
                  ),
                  Text(
                    Localizations.localeOf(context).languageCode == 'ar'
                        ? result.summaryAr
                        : result.summary,
                  ),
                  if (result.uncertain && result.style != null)
                    Text(strings.classificationUncertain),
                  const SizedBox(height: StudioSpace.s),
                  if (result.alternatives.isNotEmpty)
                    Text(
                      strings.classificationAlternatives,
                      style: text.titleMedium,
                    ),
                  for (final style in result.alternatives)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(classifierStyleLabel(strings, style)),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
