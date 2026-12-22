import 'package:roeya/core/widgets/studio_feedback.dart';
import 'package:roeya/core/widgets/studio_controls.dart';
import 'package:roeya/core/widgets/studio_motion.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:roeya/core/localization/app_localizations.dart';
import 'package:roeya/core/utils/image_payload.dart';
import 'package:roeya/core/constants/feature_flags.dart';
import 'package:roeya/features/design/domain/entities/design_input.dart';
import 'package:roeya/features/design/presentation/manager/design_cubit.dart';
import 'package:roeya/features/design/presentation/views/design_view.dart';
import 'package:roeya/features/projects/domain/entities/saved_project.dart';
import 'package:roeya/features/projects/presentation/manager/projects_cubit.dart';
import 'package:roeya/features/projects/presentation/widgets/project_title_dialog.dart';
import 'package:roeya/features/projects/presentation/widgets/saved_projects_skeleton.dart';

class SavedProjectsView extends StatefulWidget {
  const SavedProjectsView({super.key, required this.createDesign});

  final DesignCubit Function() createDesign;
  @override
  State<SavedProjectsView> createState() => _SavedProjectsViewState();
}

class _SavedProjectsViewState extends State<SavedProjectsView> {
  bool _favoritesOnly = false;
  bool _opening = false;
  bool get _ar => Directionality.of(context) == TextDirection.rtl;

  Future<void> _rename(SavedProject project) async {
    final value = await showDialog<String>(
      context: context,
      animationStyle: StudioMotion.enabled(context)
          ? const AnimationStyle(
              duration: StudioMotion.quick,
              reverseDuration: StudioMotion.quick,
            )
          : AnimationStyle.noAnimation,
      builder: (_) => ProjectTitleDialog(title: project.title, arabic: _ar),
    );
    if (value != null && mounted) {
      await context.read<ProjectsCubit>().rename(project, value);
    }
  }

  Future<void> _delete(SavedProject project) async {
    final confirmed = await showDialog<bool>(
      context: context,
      animationStyle: StudioMotion.enabled(context)
          ? const AnimationStyle(
              duration: StudioMotion.quick,
              reverseDuration: StudioMotion.quick,
            )
          : AnimationStyle.noAnimation,
      builder: (context) => AlertDialog(
        title: Text(_ar ? 'حذف المشروع؟' : 'Delete project?'),
        content: Text(project.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_ar ? 'إلغاء' : 'Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(_ar ? 'حذف' : 'Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await context.read<ProjectsCubit>().delete(project);
    }
  }

  Future<void> _open(SavedProject project, {String? export}) async {
    if (_opening) return;
    setState(() => _opening = true);
    final projects = context.read<ProjectsCubit>();
    ImagePayload? image;
    Map<DesignImageRole, ImagePayload> references = const {};
    try {
      if (export == null) {
        (:image, :references) = await projects.preview(project);
      } else {
        final saved = await projects.export(
          project,
          share: export == 'share',
          pdf: export == 'pdf',
        );
        if (saved && mounted) _message(_ar ? 'تم الحفظ' : 'Saved');
      }
    } catch (_) {
      if (mounted) {
        _message(
          _ar ? 'الصورة المحفوظة غير متاحة. تحقق من الاتصال وإعدادات التخزين.' : 'Saved image unavailable. Check your connection and storage configuration.',
        );
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
    if (!mounted || export != null) return;
    final design = widget.createDesign()
      ..openSaved(project, image, references: references);
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => design),
            BlocProvider.value(value: projects),
          ],
          child: Scaffold(
            appBar: AppBar(title: Text(project.title)),
            body: const DesignView(),
          ),
        ),
      ),
    );
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<ProjectsCubit, ProjectsState>(
    builder: (context, state) {
      final strings = AppLocalizations.of(context);
      final cubit = context.read<ProjectsCubit>();
      final projects = state.projects
          .where((x) => !_favoritesOnly || x.favorite)
          .toList();
      return SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async => cubit.load(),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              24,
              24,
              24,
              24 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              Text(
                strings.saved,
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              Text(
                FeatureFlags.projectSync
                    ? (_ar
                          ? 'مشاريع حسابك في التخزين السحابي الخاص.'
                          : 'Your projects in private cloud storage.')
                    : (_ar
                          ? 'محفوظة بأمان على هذا الجهاز. حذف التطبيق يزيل المشاريع المحلية.'
                          : 'Stored securely on this device. Uninstalling removes local projects.'),
              ),
              SwitchListTile(
                title: Text(_ar ? 'المفضلة فقط' : 'Favorites only'),
                value: _favoritesOnly,
                onChanged: (value) => setState(() => _favoritesOnly = value),
              ),
              if (!state.loading && (state.busy || _opening))
                const LinearProgressIndicator(),
              if (state.loading && projects.isEmpty && state.failure == null)
                const SavedProjectsSkeleton(),
              if (state.failure != null) ...[
                Text(
                  !FeatureFlags.projectSync
                      ? (_ar
                            ? 'تعذر قراءة المشاريع المحفوظة على الجهاز. أعد المحاولة.'
                            : 'Could not read projects saved on this device. Retry to reload.')
                      : (_ar
                            ? 'تعذر مزامنة المشاريع. تحقق من الاتصال وإعدادات Firebase.'
                            : 'Could not sync projects. Check your connection and Firebase configuration.'),
                ),
                TextButton(
                  onPressed: cubit.load,
                  child: Text(strings.retryLabel),
                ),
              ],
              if (!state.loading && projects.isEmpty && state.failure == null)
                StudioCard(
                  child: StudioStateBlock(
                    status: StudioStatus.empty,
                    title: _favoritesOnly
                        ? (_ar
                              ? 'لا توجد مشاريع مفضلة'
                              : 'No favorite projects')
                        : strings.savedEmpty,
                  ),
                ),
              for (final project in projects)
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        title: Text(project.title),
                        subtitle: Text(switch (project.type) {
                          'residential' => strings.residential,
                          'commercial' => strings.commercial,
                          'administrative' => strings.administrative,
                          'hospitality' => strings.hospitality,
                          _ => project.type,
                        }),
                        onTap: state.busy || _opening
                            ? null
                            : () => _open(project),
                        trailing: IconButton(
                          tooltip: _ar ? 'المفضلة' : 'Favorite',
                          onPressed: state.busy || _opening
                              ? null
                              : () => cubit.favorite(project),
                          icon: Icon(
                            project.favorite
                                ? Icons.favorite
                                : Icons.favorite_border,
                          ),
                        ),
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton(
                            onPressed: state.busy || _opening
                                ? null
                                : () => _rename(project),
                            child: Text(_ar ? 'تعديل الاسم' : 'Rename'),
                          ),
                          TextButton(
                            onPressed: state.busy || _opening
                                ? null
                                : () => _delete(project),
                            child: Text(_ar ? 'حذف' : 'Delete'),
                          ),
                          if (project.imageExtension != null)
                            for (final (action, label) in [
                              ('download', strings.downloadDesign),
                              ('share', strings.shareDesign),
                              ('pdf', strings.exportPdf),
                            ])
                              TextButton(
                                onPressed: _opening || state.busy
                                    ? null
                                    : () => _open(project, export: action),
                                child: Text(label),
                              ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
