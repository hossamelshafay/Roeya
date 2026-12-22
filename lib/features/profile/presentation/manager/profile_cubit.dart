import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'package:roeya/features/auth/domain/entities/auth_account.dart';
import 'package:roeya/features/profile/data/repos/profile_repo.dart';

part 'profile_state.dart';

@injectable
class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit(this._repository) : super(const ProfileState());
  final ProfileRepository _repository;

  Future<void> save(AuthAccount account) async {
    if (isClosed || state.saving) return;
    emit(const ProfileState(saving: true));
    ProfileWriteResult result;
    try {
      result = await _repository.save(account);
    } catch (_) {
      result = ProfileWriteResult.unavailable;
    }
    if (!isClosed) emit(ProfileState(result: result));
  }
}
