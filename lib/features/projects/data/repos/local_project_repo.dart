import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:roeya/core/utils/image_payload.dart';
import 'package:roeya/features/design/domain/entities/design_input.dart';
import 'package:roeya/features/design/domain/entities/design_result.dart';
import 'package:roeya/features/furniture/data/data_sources/planner_store.dart';
import 'package:roeya/features/furniture/domain/entities/furniture_catalog.dart';
import 'package:roeya/features/projects/domain/entities/saved_project.dart';
import 'package:roeya/features/projects/data/repos/project_repo.dart';

import '../data_sources/android_project_storage.dart';

/// AES-GCM project storage in Android's no-backup app directory.
/// Authentication chooses the owner partition; no public media URLs are stored.
class LocalProjectRepository implements ProjectRepository {
  LocalProjectRepository(
    this._auth,
    this._preferences, {
    this.storage = const AndroidProjectStorage(),
  });
  final FirebaseAuth _auth;
  final SharedPreferences _preferences;
  final AndroidProjectStorage storage;
  final _changes = StreamController<void>.broadcast();

  String get _uid {
    final user = _auth.currentUser;
    if (user == null || (!user.emailVerified && user.phoneNumber == null)) {
      throw StateError('A verified account is required.');
    }
    return user.uid;
  }

  void _check(String uid) {
    if (_uid != uid) throw StateError('Session changed.');
  }

  Future<T?> _call<T>(
    String method,
    String uid, {
    String? id,
    String? part,
    Uint8List? bytes,
  }) async {
    _check(uid);
    final result = await storage.invoke<T>(
      method,
      uid,
      id: id,
      part: part,
      bytes: bytes,
    );
    _check(uid);
    return result;
  }

  Future<SavedProject?> _read(String uid, String id) async {
    final bytes = await _call<Uint8List>('read', uid, id: id, part: 'metadata');
    if (bytes == null) return null;
    final json = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    if (json['ownerId'] != uid) throw StateError('Project owner mismatch.');
    return SavedProject.fromJson(
      id,
      json,
      DateTime.parse(json['updatedAt'] as String),
    );
  }

  Future<List<SavedProject>> _list(String uid) async {
    final ids = await _call<List<Object?>>('list', uid);
    if (ids == null) throw StateError('Project storage is unavailable.');
    final projects = <SavedProject>[];
    for (final id in ids.cast<String>()) {
      final project = await _read(uid, id);
      if (project != null) projects.add(project);
    }
    projects.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return projects;
  }

  @override
  Stream<List<SavedProject>> watchProjects() {
    final uid = _uid;
    return Stream.multi((controller) {
      var version = 0;
      var active = true;
      Future<void> refresh() async {
        final request = ++version;
        try {
          final projects = await _list(uid);
          if (active && request == version) controller.add(projects);
        } catch (error, stack) {
          if (active && request == version) controller.addError(error, stack);
        }
      }

      final subscription = _changes.stream.listen((_) => unawaited(refresh()));
      unawaited(refresh());
      controller.onCancel = () {
        active = false;
        unawaited(subscription.cancel());
      };
    });
  }

  Future<void> _write(String uid, String id, Map<String, dynamic> data) async {
    final bytes = Uint8List.fromList(
      utf8.encode(
        jsonEncode({
          ...data,
          'ownerId': uid,
          'updatedAt': DateTime.now().toUtc().toIso8601String(),
        }),
      ),
    );
    final saved = await _call<bool>(
      'write',
      uid,
      id: id,
      part: 'metadata',
      bytes: bytes,
    );
    if (saved != true) throw StateError('Project metadata was not saved.');
  }

  @override
  Future<void> saveDesign(DesignInput input, DesignResult result) async {
    final uid = _uid;
    if (!result.conceptAvailable && result.image == null) {
      throw StateError('No generated result.');
    }
    final random = Random.secure();
    final id = base64UrlEncode(List.generate(18, (_) => random.nextInt(256)));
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
    try {
      if (image != null) {
        final saved = await _call<bool>(
          'write',
          uid,
          id: id,
          part: 'image',
          bytes: image.bytes,
        );
        if (saved != true) throw StateError('Project image was not saved.');
      }
      for (final entry in input.images.entries) {
        final saved = await _call<bool>(
          'write',
          uid,
          id: id,
          part: 'source_${entry.key.name}',
          bytes: entry.value.bytes,
        );
        if (saved != true) throw StateError('Project reference was not saved.');
      }
      await _write(uid, id, project.toJson());
    } catch (_) {
      // An interrupted save never becomes a successful project entry.
      if (_auth.currentUser?.uid == uid) {
        try {
          await _call<bool>('delete', uid, id: id);
        } catch (_) {
          /* Preserve storage error. */
        }
      }
      rethrow;
    }
    _changes.add(null);
  }

  @override
  Future<void> update(
    SavedProject project, {
    String? title,
    bool? favorite,
  }) async {
    final uid = _uid;
    final existing = await _read(uid, project.id);
    if (existing == null) throw StateError('Project no longer exists.');
    if (title != null && (title.trim().isEmpty || title.trim().length > 200)) {
      throw const FormatException('Use a project title of 1–200 characters.');
    }
    await _write(uid, project.id, {
      ...existing.toJson(),
      if (title != null) 'title': title.trim(),
      'favorite': ?favorite,
    });
    _changes.add(null);
  }

  @override
  Future<ImagePayload?> image(SavedProject project) async {
    final uid = _uid;
    if (project.imageExtension == null) return null;
    final bytes = await _call<Uint8List>(
      'read',
      uid,
      id: project.id,
      part: 'image',
    );
    if (bytes == null) throw StateError('Saved image is unavailable.');
    final image = ImagePayload(bytes, maxBytes: ImagePayload.maxResultBytes);
    if (image.kind.extension != project.imageExtension) {
      throw const FormatException('Saved image type mismatch.');
    }
    return image;
  }

  @override
  Future<Map<DesignImageRole, ImagePayload>> references(
    SavedProject project,
  ) async {
    final uid = _uid;
    final extensions = project.input['imageExtensions'] as Map? ?? {};
    final images = <DesignImageRole, ImagePayload>{};
    for (final role in DesignImageRole.values) {
      if (!extensions.containsKey(role.name)) continue;
      final bytes = await _call<Uint8List>(
        'read',
        uid,
        id: project.id,
        part: 'source_${role.name}',
      );
      if (bytes == null) throw StateError('Saved reference is unavailable.');
      final image = ImagePayload(bytes);
      if (image.kind.extension != extensions[role.name]) {
        throw const FormatException('Reference type mismatch.');
      }
      images[role] = image;
    }
    return images;
  }

  @override
  Future<void> deleteAllForOwner(String uid) async {
    _check(uid);
    final projects = await watchProjects().first;
    for (final project in projects) {
      _check(uid);
      await delete(project);
    }
  }

  @override
  Future<void> delete(SavedProject project) async {
    final uid = _uid;
    final deleted = await _call<bool>('delete', uid, id: project.id);
    if (deleted != true) throw StateError('Project was not deleted.');
    _changes.add(null);
  }

  @override
  Stream<List<FurniturePlannerItem>> watchPlanner() async* {
    yield PlannerStore(_preferences, _uid).read();
  }

  @override
  Future<void> savePlanner(List<FurniturePlannerItem> items) =>
      PlannerStore(_preferences, _uid).write(items);
}
