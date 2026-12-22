import 'package:roeya/features/auth/domain/entities/auth_account.dart';

enum ProfileWriteResult { saved, forbidden, unavailable }

abstract interface class ProfileRepository {
  Future<ProfileWriteResult> save(AuthAccount account);
}
