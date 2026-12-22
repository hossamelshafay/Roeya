abstract final class FeatureFlags {
  // Enable only after reviewing/deploying the included ownership rules.
  static const projectSync = bool.fromEnvironment('ROEYA_PROJECT_SYNC');
  static const phoneAuth = bool.fromEnvironment('ROEYA_PHONE_AUTH');
  static const firestoreProfile = bool.fromEnvironment(
    'ROEYA_FIRESTORE_PROFILE',
  );
}
