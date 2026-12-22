import 'package:roeya/core/utils/image_payload.dart';
import 'package:roeya/features/design/domain/entities/design_input.dart';
import 'package:roeya/features/design/domain/entities/design_result.dart';
import 'package:roeya/features/furniture/domain/entities/furniture_catalog.dart';
import 'package:roeya/features/projects/domain/entities/saved_project.dart';
import 'package:roeya/features/projects/data/data_sources/private_project_media.dart';
import 'package:roeya/features/projects/data/data_sources/firestore_project_source.dart';
import 'package:roeya/features/projects/data/data_sources/firebase_project_owner_source.dart';
import 'package:roeya/features/projects/data/repos/project_repo.dart';

class FirebaseProjectRepository implements ProjectRepository {
  FirebaseProjectRepository(this._documents, this._owner, this._media);
  final FirestoreProjectSource _documents;
  final FirebaseProjectOwnerSource _owner;
  final PrivateProjectMedia _media;

  String get _uid => _owner.currentOwner;

  void _check(String uid) => _owner.verifyOwner(uid);

  @override
  Stream<List<SavedProject>> watchProjects() {
    final uid = _uid;
    return _documents.watchProjects(uid).map((projects) {
      _check(uid);
      return projects;
    });
  }

  @override
  Future<void> saveDesign(DesignInput input, DesignResult result) async {
    final uid = _uid;
    if (!result.conceptAvailable && result.image == null) {
      throw StateError('There is no generated result to save.');
    }
    final id = _documents.newProjectId(uid);
    final image = result.image;
    final project = SavedProject(
      id: id,
      title:
          input.text(DesignField.name) ??
          input.text(DesignField.space) ??
          'ROEYA',
      type: input.type?.name ?? '',
      result: result,
      imageExtension: image?.kind.extension,
      updatedAt: DateTime.now(),
      input: {
        'style': input.style,
        'language': input.language,
        'palette': input.palette,
        'imageExtensions': {
          for (final entry in input.images.entries)
            entry.key.name: entry.value.kind.extension,
        },
        'fields': {
          for (final entry in input.fields.entries) entry.key.name: entry.value,
        },
      },
    );
    // Metadata is written first so a failed image upload can be retried/deleted.
    await _documents.saveProject(
      uid,
      project,
      hasMedia: image != null || input.images.isNotEmpty,
    );
    if (image != null || input.images.isNotEmpty) {
      try {
        _check(uid);
        if (image != null) await _media.upload(uid, id, image);
        for (final entry in input.images.entries) {
          _check(uid);
          await _media.upload(uid, id, entry.value, name: entry.key.name);
        }
        _check(uid);
        await _documents.setMediaState(uid, id, 'ready');
      } catch (_) {
        // Keep the metadata and error visible; never claim the image was saved.
        if (_owner.isCurrentOwner(uid)) {
          await _documents.setMediaState(uid, id, 'failed');
        }
        rethrow;
      }
    }
  }

  @override
  Future<void> update(
    SavedProject project, {
    String? title,
    bool? favorite,
  }) async {
    final uid = _uid;
    if (title != null && (title.trim().isEmpty || title.trim().length > 200)) {
      throw const FormatException('Use a project title of 1–200 characters.');
    }
    await _documents.updateProject(
      uid,
      project.id,
      title: title?.trim(),
      favorite: favorite,
    );
  }

  @override
  Future<ImagePayload?> image(SavedProject project) async {
    final ext = project.imageExtension;
    return ext == null ? null : _media.read(_uid, project.id, ext);
  }

  @override
  Future<Map<DesignImageRole, ImagePayload>> references(
    SavedProject project,
  ) async {
    final uid = _uid;
    final extensions = project.input['imageExtensions'] as Map? ?? {};
    final images = <DesignImageRole, ImagePayload>{};
    for (final role in DesignImageRole.values) {
      if (extensions[role.name] is! String) continue;
      _check(uid);
      final image = await _media.read(
        uid,
        project.id,
        extensions[role.name] as String,
        name: role.name,
      );
      if (image.kind.extension != extensions[role.name]) {
        throw const FormatException('Reference type mismatch.');
      }
      images[role] = ImagePayload(image.bytes);
    }
    return images;
  }

  @override
  Future<void> deleteAllForOwner(String uid) async {
    _check(uid);
    final projects = await _documents.listProjects(uid);
    for (final project in projects) {
      _check(uid);
      await _delete(uid, project);
    }
    _check(uid);
    await _documents.deletePlanner(uid);
  }

  @override
  Future<void> delete(SavedProject project) async {
    final uid = _uid;
    await _delete(uid, project);
  }

  Future<void> _delete(String uid, SavedProject project) async {
    if (project.imageExtension case final ext?) {
      await _media.delete(uid, project.id, ext);
    }
    final extensions = project.input['imageExtensions'] as Map? ?? {};
    for (final role in DesignImageRole.values) {
      if (extensions[role.name] is String) {
        _check(uid);
        await _media.delete(
          uid,
          project.id,
          extensions[role.name] as String,
          name: role.name,
        );
      }
    }
    _check(uid);
    await _documents.deleteProject(uid, project.id);
  }

  @override
  Stream<List<FurniturePlannerItem>> watchPlanner() {
    final uid = _uid;
    return _documents.watchPlanner(uid).map((items) {
      _check(uid);
      return items;
    });
  }

  @override
  Future<void> savePlanner(List<FurniturePlannerItem> items) async {
    final uid = _uid;
    if (items.length > 200 ||
        items.any(
          (x) =>
              x.quantity < 1 ||
              x.quantity > 999 ||
              !x.price.isFinite ||
              x.price < 0,
        )) {
      throw const FormatException('Planner limit exceeded.');
    }
    await _documents.savePlanner(uid, items);
  }
}
