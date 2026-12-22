import 'package:firebase_auth/firebase_auth.dart';
import 'package:injectable/injectable.dart';

import 'package:roeya/core/constants/feature_flags.dart';

@lazySingleton
class FirebaseProjectOwnerSource {
  const FirebaseProjectOwnerSource(this._auth);

  final FirebaseAuth _auth;

  String get currentOwner {
    if (!FeatureFlags.projectSync) {
      throw StateError('Secure project sync has not been configured.');
    }
    final user = _auth.currentUser;
    if (user == null || (!user.emailVerified && user.phoneNumber == null)) {
      throw StateError('A verified account is required.');
    }
    return user.uid;
  }

  void verifyOwner(String owner) {
    if (currentOwner != owner) throw StateError('Session changed.');
  }

  bool isCurrentOwner(String owner) => _auth.currentUser?.uid == owner;
}
