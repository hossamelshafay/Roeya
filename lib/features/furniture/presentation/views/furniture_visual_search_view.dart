import '../../../../core/widgets/studio_photo_picker.dart';
import '../../../../core/theme/studio_assets.dart';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/failure_localization.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_controls.dart';
import '../../../../core/widgets/studio_image.dart';
import '../../../../core/widgets/studio_feedback.dart';

import '../../domain/entities/visual_search_result.dart';
import '../widgets/product_image.dart';
import '../widgets/product_details.dart';
import '../widgets/furniture_skeletons.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../manager/visual_search_cubit.dart';

class FurnitureVisualSearchView extends StatelessWidget {
  const FurnitureVisualSearchView({super.key, required this.createSearch});

  final VisualSearchCubit Function() createSearch;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => createSearch(),
    child: const _SearchContent(),
  );
}

class _SearchContent extends StatelessWidget {
  const _SearchContent();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<VisualSearchCubit>().state;
    final actions = context.read<VisualSearchCubit>();
    final bytes = state.bytes;
    final result = state.data;
    final busy = state.busy;
    final selectedClass = state.selectedClass;
    final strings = AppLocalizations.of(context);
    final error = switch (state.issue) {
      VisualSearchIssue.accountUnavailable =>
        _ar(context)
            ? 'خدمة التحقق من الحساب غير متاحة على الخادم.'
            : 'Account verification is unavailable on the server.',
      VisualSearchIssue.modelUnavailable =>
        _ar(context)
            ? 'البحث بالصور غير متاح لأن نموذج البحث المدرب أو موارده غير متاحة على الخادم.'
            : 'Photo search is unavailable because its trained model or runtime resources are missing on the server.',
      VisualSearchIssue.validation =>
        (_ar(context) ? state.arabic : state.english) ??
            state.failure?.localizedMessage(strings),
      null => state.failure?.localizedMessage(strings),
    };
    final rows = result?.matches ?? const [];
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _ar(context) ? 'البحث عن الأثاث بالصورة' : 'Furniture visual search',
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: StudioContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _ar(context)
                      ? 'ارفع صورة لقطعة أثاث للعثور على المنتجات المشابهة.'
                      : 'Upload a furniture photo to find similar catalog products.',
                ),
                const SizedBox(height: StudioSpace.m),
                if (bytes == null)
                  StudioPhotoPicker(
                    asset: StudioAssets.chair,
                    label: _ar(context)
                        ? 'اختيار صورة الأثاث'
                        : 'Choose a furniture image',
                    onTap: busy ? null : actions.pick,
                  )
                else
                  StudioCard(
                    onTap: busy ? null : actions.pick,
                    child: StudioImage.memory(
                      bytes,
                      height: 220,
                      fit: BoxFit.contain,
                    ),
                  ),
                const SizedBox(height: StudioSpace.s),
                StudioButton(
                  label: _ar(context)
                      ? 'تحليل الصورة وعرض المشابه'
                      : 'Analyze image and show similar',
                  busy: busy,
                  onPressed: bytes == null || busy
                      ? null
                      : () => actions.search(),
                ),
                if (busy)
                  TextButton(
                    onPressed: actions.cancel,
                    child: Text(strings.cancelLabel),
                  ),
                if (bytes != null)
                  TextButton(
                    onPressed: busy ? null : actions.remove,
                    child: Text(strings.removePhoto),
                  ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: StudioSpace.s),
                    child: StudioStateBlock(
                      status: StudioStatus.error,
                      title: error,
                    ),
                  ),
                if (busy && result == null)
                  const FurnitureProductsSkeleton(count: 2),
                if (result?.predicted case final predicted?) ...[
                  const SizedBox(height: StudioSpace.m),
                  Text(
                    '${_ar(context) ? 'الفئة المتوقعة' : 'Detected category'}: ${_predictionLabel(predicted, _ar(context), headline: true)}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
                if (result?.alternatives case final predictions?)
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final prediction in predictions)
                        ChoiceChip(
                          label: Text(
                            _predictionLabel(prediction, _ar(context)),
                          ),
                          selected:
                              (selectedClass ?? result?.activeClass) ==
                              prediction.id,
                          onSelected: busy
                              ? null
                              : (_) => actions.selectClass(prediction.id),
                        ),
                    ],
                  ),
                if (result?.lowConfidence == true)
                  Text(
                    _ar(context)
                        ? 'الثقة منخفضة؛ يمكنك اختيار فئة أخرى أعلاه.'
                        : 'Low confidence; you can select another category above.',
                  ),
                if (rows.isNotEmpty) ...[
                  const SizedBox(height: StudioSpace.m),
                  Text(
                    _ar(context) ? 'منتجات مشابهة' : 'Similar products',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  for (final row in rows)
                    Padding(
                      padding: const EdgeInsets.only(top: StudioSpace.xs),
                      child: StudioCard(
                        onTap: () {
                          showProductDetails(
                            context,
                            actions.createProductDetails,
                            actions.productImage,
                            row.product,
                          );
                        },
                        child: Row(
                          children: [
                            ProductImage(
                              path: row.product.image,
                              loadImage: actions.productImage,
                            ),
                            const SizedBox(width: StudioSpace.s),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(row.product.name),
                                  Text('${row.displayPrice} EGP'),
                                  Text(row.product.specs),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
                if (busy && result != null)
                  const FurnitureProductsSkeleton(count: 2)
                else if (result?.hasMore == true)
                  StudioButton(
                    label: strings.loadMore,
                    busy: busy,
                    onPressed: busy ? null : () => actions.search(more: true),
                  ),
                TextButton(
                  onPressed: () => context.pop(),
                  child: Text(strings.backLabel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool _ar(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl;
}

String _predictionLabel(
  VisualSearchPrediction prediction,
  bool arabic, {
  bool headline = false,
}) {
  final name =
      (arabic ? prediction.arabic : prediction.english) ??
      (headline ? prediction.label : null) ??
      prediction.id ??
      (headline ? '' : 'null');
  final confidence = prediction.confidence;
  return confidence == null
      ? name
      : '$name (${(confidence * 100).toStringAsFixed(1)}%)';
}
