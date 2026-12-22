import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AccountCleanupSource {
  const AccountCleanupSource(this._preferences, this._firestore);

  final SharedPreferences _preferences;
  final FirebaseFirestore Function() _firestore;

  Future<void> deleteProfile(String owner) =>
      _firestore().collection('users').doc(owner).delete();

  Future<void> deletePlanner(String owner) async {
    if (!await _preferences.remove(
      'roeya.planner.v1.${Uri.encodeComponent(owner)}',
    )) {
      throw StateError('Planner cleanup failed');
    }
  }
}
