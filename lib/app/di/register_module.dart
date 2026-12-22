import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:roeya/features/furniture/data/data_sources/planner_store.dart';
import 'package:roeya/features/furniture/data/repos/planner_repo.dart';

/// Injectable module registering external SDK singletons.
@module
abstract class RegisterModule {
  @preResolve
  Future<SharedPreferences> get prefs => SharedPreferences.getInstance();

  @lazySingleton
  FirebaseAuth get firebaseAuth => FirebaseAuth.instance;

  @lazySingleton
  FirebaseFirestore get firestore => FirebaseFirestore.instance;

  PlannerRepository plannerStore(
    SharedPreferences preferences,
    FirebaseAuth auth,
  ) => PlannerStore(preferences, auth.currentUser?.uid);
}
