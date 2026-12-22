import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseException;

import '../data_sources/firestore_profile_source.dart';

import 'package:injectable/injectable.dart';

import 'package:roeya/core/constants/feature_flags.dart';
import 'package:roeya/features/auth/domain/entities/auth_account.dart';
import 'package:roeya/features/profile/data/repos/profile_repo.dart';

@LazySingleton(as: ProfileRepository)
class ProfileRepositoryImp implements ProfileRepository {
  const ProfileRepositoryImp(this._source);
  final FirestoreProfileSource _source;

  @override
  Future<ProfileWriteResult> save(AuthAccount account) async {
    if (!FeatureFlags.firestoreProfile) return ProfileWriteResult.unavailable;
    final current = _source.currentUser;
    if (current == null ||
        current.uid != account.uid ||
        (current.email == null
            ? (current.phoneNumber?.isEmpty ?? true)
            : !current.emailVerified)) {
      return ProfileWriteResult.forbidden;
    }
    try {
      await _source.save(current.uid, current.displayName);
      return ProfileWriteResult.saved;
    } on FirebaseException catch (error) {
      return error.code == 'permission-denied' ||
              error.code == 'unauthenticated'
          ? ProfileWriteResult.forbidden
          : ProfileWriteResult.unavailable;
    }
  }
}
