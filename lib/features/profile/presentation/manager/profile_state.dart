part of 'profile_cubit.dart';

class ProfileState {
  const ProfileState({this.saving = false, this.result});
  final bool saving;
  final ProfileWriteResult? result;
}
