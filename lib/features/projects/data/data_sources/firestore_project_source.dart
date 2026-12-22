import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:injectable/injectable.dart';

import 'package:roeya/features/furniture/domain/entities/furniture_catalog.dart';
import 'package:roeya/features/projects/domain/entities/saved_project.dart';

@lazySingleton
class FirestoreProjectSource {
  const FirestoreProjectSource(this._store);

  final FirebaseFirestore _store;

  CollectionReference<Map<String, dynamic>> _projects(String uid) =>
      _store.collection('users').doc(uid).collection('projects');

  DocumentReference<Map<String, dynamic>> _planner(String uid) => _store
      .collection('users')
      .doc(uid)
      .collection('workspace')
      .doc('planner');

  String newProjectId(String uid) => _projects(uid).doc().id;

  Stream<List<SavedProject>> watchProjects(String uid) =>
      _projects(uid)
          .orderBy('updatedAt', descending: true)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map((doc) => _project(doc.id, doc.data()))
                .toList(growable: false),
          );

  Future<List<SavedProject>> listProjects(String uid) async {
    final snapshot = await _projects(uid)
        .get(const GetOptions(source: Source.server));
    return snapshot.docs
        .map((doc) => _project(doc.id, doc.data()))
        .toList(growable: false);
  }

  Future<void> saveProject(
    String uid,
    SavedProject project, {
    required bool hasMedia,
  }) => _projects(uid).doc(project.id).set({
    ...project.toJson(),
    'ownerId': uid,
    'mediaState': hasMedia ? 'uploading' : 'none',
    'updatedAt': FieldValue.serverTimestamp(),
  });

  Future<void> setMediaState(String uid, String id, String state) =>
      _projects(uid).doc(id).update({
        'mediaState': state,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Future<void> updateProject(
    String uid,
    String id, {
    String? title,
    bool? favorite,
  }) => _projects(uid).doc(id).update({
    'title': ?title,
    'favorite': ?favorite,
    'updatedAt': FieldValue.serverTimestamp(),
  });

  Future<void> deleteProject(String uid, String id) =>
      _projects(uid).doc(id).delete();

  Future<void> deletePlanner(String uid) => _planner(uid).delete();

  Stream<List<FurniturePlannerItem>> watchPlanner(String uid) => _planner(uid)
      .snapshots()
      .map(
        (doc) => (doc.data()?['items'] as List? ?? [])
            .map(_plannerItem)
            .toList(growable: false),
      );

  Future<void> savePlanner(String uid, List<FurniturePlannerItem> items) =>
      _planner(uid).set({
        'items': [
          for (final item in items)
            {
              'id': item.id,
              'title': item.title,
              'price': item.price,
              'estimated': item.estimated,
              'quantity': item.quantity,
            },
        ],
        'updatedAt': FieldValue.serverTimestamp(),
      });

  SavedProject _project(String id, Map<String, dynamic> data) =>
      SavedProject.fromJson(
        id,
        data,
        (data['updatedAt'] as Timestamp?)?.toDate() ??
            DateTime.fromMillisecondsSinceEpoch(0),
      );

  FurniturePlannerItem _plannerItem(Object? value) {
    final row = Map<String, dynamic>.from(value as Map);
    final quantity = row['quantity'] as int;
    final price = (row['price'] as num).toDouble();
    if (quantity < 1 || quantity > 999 || !price.isFinite || price < 0) {
      throw const FormatException('Invalid saved planner item.');
    }
    return FurniturePlannerItem(
      id: row['id'] as String,
      title: row['title'] as String,
      price: price,
      estimated: row['estimated'] as bool,
      quantity: quantity,
    );
  }
}
