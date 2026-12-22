part of 'projects_cubit.dart';

class ProjectsState {
  const ProjectsState({
    this.projects = const [],
    this.loading = true,
    this.busy = false,
    this.failure,
    this.saved = false,
  });
  final List<SavedProject> projects;
  final bool loading, busy, saved;
  final Failure? failure;
}
