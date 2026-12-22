import 'package:firebase_core/firebase_core.dart';
import 'package:roeya/firebase_options.dart';

/// Safe Firebase initialization wrapper preserving `DefaultFirebaseOptions`.
abstract final class FirebaseService {
  static bool _initialized = false;
  static Object? _initializationError;

  static bool get isInitialized => _initialized;
  static Object? get initializationError => _initializationError;

  static Future<void> initialize() async {
    if (_initialized) return;
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _initialized = true;
      _initializationError = null;
    } catch (e) {
      _initialized = false;
      _initializationError = e;
      rethrow;
    }
  }
}
