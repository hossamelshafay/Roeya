import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:roeya/core/errors/error_handler.dart';
import 'package:roeya/core/errors/failures.dart';
import 'package:roeya/core/services/android_media_service.dart';
import 'package:roeya/core/utils/image_payload.dart';
import 'package:roeya/features/design/domain/entities/design_input.dart';
import 'package:roeya/features/design/domain/entities/design_result.dart';
import 'package:roeya/features/projects/data/repos/project_repo.dart';
import 'package:roeya/features/projects/domain/entities/saved_project.dart';

part 'projects_state.dart';

class ProjectsCubit extends Cubit<ProjectsState> {
  ProjectsCubit(this._repository, {this.media = const AndroidMediaService()})
    : super(const ProjectsState());
  final ProjectRepository _repository;
  final AndroidMediaService media;
  StreamSubscription<List<SavedProject>>? _subscription;
  bool _working = false;

  void load() {
    unawaited(_subscription?.cancel());
    emit(ProjectsState(projects: state.projects, busy: _working));
    try {
      _subscription = _repository.watchProjects().listen((projects) {
        if (!isClosed) {
          emit(
            ProjectsState(
              projects: List.unmodifiable(projects),
              loading: false,
              busy: state.busy,
              saved: state.saved,
            ),
          );
        }
      }, onError: (Object error) => _error(error));
    } catch (error) {
      _error(error);
    }
  }

  void _error(Object error) {
    if (!isClosed) {
      emit(
        ProjectsState(
          projects: state.projects,
          loading: false,
          busy: _working,
          failure: ErrorHandler.handle(error),
        ),
      );
    }
  }

  Future<void> _run(
    Future<void> Function() action, {
    bool saved = false,
  }) async {
    if (_working) return;
    _working = true;
    emit(ProjectsState(projects: state.projects, loading: false, busy: true));
    try {
      await action();
      if (!isClosed) {
        emit(
          ProjectsState(projects: state.projects, loading: false, saved: saved),
        );
      }
    } catch (error) {
      _working = false;
      _error(error);
    } finally {
      _working = false;
    }
  }

  Future<void> save(DesignInput input, DesignResult result) =>
      _run(() => _repository.saveDesign(input, result), saved: true);
  Future<void> rename(SavedProject project, String title) =>
      _run(() => _repository.update(project, title: title));
  Future<void> favorite(SavedProject project) =>
      _run(() => _repository.update(project, favorite: !project.favorite));
  Future<void> delete(SavedProject project) =>
      _run(() => _repository.delete(project));

  Future<({ImagePayload? image, Map<DesignImageRole, ImagePayload> references})>
  preview(SavedProject project) async {
    final image = await _repository.image(project);
    final references = await _repository.references(project);
    return (image: image, references: references);
  }

  Future<bool> export(
    SavedProject project, {
    required bool share,
    required bool pdf,
  }) async {
    final image = await _repository.image(project);
    if (image == null) throw StateError('No saved image.');
    if (isClosed) return false;
    if (share) {
      await media.share(image.bytes, image.kind.mime, image.kind.extension);
      return false;
    }
    return media.save(
      image.bytes,
      image.kind.mime,
      pdf ? 'pdf' : image.kind.extension,
      pdf: pdf,
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
