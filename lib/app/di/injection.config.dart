// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:cloud_firestore/cloud_firestore.dart' as _i974;
import 'package:firebase_auth/firebase_auth.dart' as _i59;
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;
import 'package:shared_preferences/shared_preferences.dart' as _i460;

import '../../core/network/dio_client.dart' as _i571;
import '../../core/network/health_service.dart' as _i292;
import '../../core/services/android_media_service.dart' as _i206;
import '../../core/services/local_storage_service.dart' as _i785;
import '../../features/auth/data/data_sources/firebase_auth_source.dart'
    as _i321;
import '../../features/auth/data/repos/auth_repo.dart' as _i507;
import '../../features/auth/data/repos/auth_repo_impl.dart' as _i152;
import '../../features/auth/presentation/manager/auth_cubit.dart' as _i888;
import '../../features/auth/presentation/manager/phone_auth_cubit.dart'
    as _i105;
import '../../features/auth/presentation/manager/session_cubit.dart' as _i536;
import '../../features/classification/data/data_sources/classification_data_source.dart'
    as _i24;
import '../../features/classification/data/repos/classification_repo.dart'
    as _i55;
import '../../features/classification/data/repos/classification_repo_impl.dart'
    as _i787;
import '../../features/classification/presentation/manager/classification_cubit.dart'
    as _i1037;
import '../../features/design/data/data_sources/design_data_source.dart'
    as _i1073;
import '../../features/design/data/data_sources/design_options_source.dart'
    as _i52;
import '../../features/design/data/repos/design_repo.dart' as _i248;
import '../../features/design/data/repos/design_repo_impl.dart' as _i959;
import '../../features/design/presentation/manager/design_cubit.dart' as _i767;
import '../../features/furniture/data/data_sources/furniture_data_source.dart'
    as _i281;
import '../../features/furniture/data/repos/furniture_repo.dart' as _i249;
import '../../features/furniture/data/repos/furniture_repo_impl.dart' as _i533;
import '../../features/furniture/data/repos/planner_repo.dart' as _i541;
import '../../features/profile/data/data_sources/firestore_profile_source.dart'
    as _i371;
import '../../features/profile/data/repos/profile_repo.dart' as _i687;
import '../../features/profile/data/repos/profile_repo_impl.dart' as _i1072;
import '../../features/profile/presentation/manager/profile_cubit.dart'
    as _i735;
import '../../features/projects/data/data_sources/firebase_project_owner_source.dart'
    as _i162;
import '../../features/projects/data/data_sources/firestore_project_source.dart'
    as _i102;
import '../../features/settings/data/data_sources/firebase_account_source.dart'
    as _i738;
import '../../features/settings/data/repos/settings_repo.dart' as _i878;
import '../../features/settings/data/repos/settings_repo_impl.dart' as _i181;
import '../../features/settings/presentation/manager/app_settings_cubit.dart'
    as _i968;
import 'register_module.dart' as _i291;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  Future<_i174.GetIt> init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) async {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final registerModule = _$RegisterModule();
    await gh.factoryAsync<_i460.SharedPreferences>(
      () => registerModule.prefs,
      preResolve: true,
    );
    gh.lazySingleton<_i59.FirebaseAuth>(() => registerModule.firebaseAuth);
    gh.lazySingleton<_i974.FirebaseFirestore>(() => registerModule.firestore);
    gh.lazySingleton<_i206.AndroidMediaService>(
      () => const _i206.AndroidMediaService(),
    );
    gh.lazySingleton<_i52.DesignOptionsSource>(
      () => const _i52.DesignOptionsSource(),
    );
    gh.lazySingleton<_i102.FirestoreProjectSource>(
      () => _i102.FirestoreProjectSource(gh<_i974.FirebaseFirestore>()),
    );
    gh.lazySingleton<_i371.FirestoreProfileSource>(
      () => _i371.FirestoreProfileSource(
        gh<_i974.FirebaseFirestore>(),
        gh<_i59.FirebaseAuth>(),
      ),
    );
    gh.lazySingleton<_i785.LocalStorageService>(
      () => _i785.LocalStorageService(gh<_i460.SharedPreferences>()),
    );
    gh.factory<_i541.PlannerRepository>(
      () => registerModule.plannerStore(
        gh<_i460.SharedPreferences>(),
        gh<_i59.FirebaseAuth>(),
      ),
    );
    gh.lazySingleton<_i321.FirebaseAuthSource>(
      () => _i321.FirebaseAuthSource(gh<_i59.FirebaseAuth>()),
    );
    gh.lazySingleton<_i162.FirebaseProjectOwnerSource>(
      () => _i162.FirebaseProjectOwnerSource(gh<_i59.FirebaseAuth>()),
    );
    gh.lazySingleton<_i738.FirebaseAccountSource>(
      () => _i738.FirebaseAccountSource(gh<_i59.FirebaseAuth>()),
    );
    gh.lazySingleton<_i507.AuthRepository>(
      () => _i152.AuthRepositoryImp(gh<_i321.FirebaseAuthSource>()),
    );
    gh.lazySingleton<_i878.SettingsRepository>(
      () => _i181.SettingsRepositoryImp(gh<_i785.LocalStorageService>()),
    );
    gh.lazySingleton<_i571.DioClient>(
      () => _i571.DioClient(gh<_i785.LocalStorageService>()),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i687.ProfileRepository>(
      () => _i1072.ProfileRepositoryImp(gh<_i371.FirestoreProfileSource>()),
    );
    gh.lazySingleton<_i968.AppSettingsCubit>(
      () => _i968.AppSettingsCubit(gh<_i878.SettingsRepository>()),
      dispose: (i) => i.close(),
    );
    gh.lazySingleton<_i536.SessionCubit>(
      () => _i536.SessionCubit(gh<_i507.AuthRepository>()),
      dispose: (i) => i.close(),
    );
    gh.factory<_i888.AuthCubit>(
      () => _i888.AuthCubit(gh<_i507.AuthRepository>()),
    );
    gh.factory<_i105.PhoneAuthCubit>(
      () => _i105.PhoneAuthCubit(gh<_i507.AuthRepository>()),
    );
    gh.lazySingleton<_i292.HealthService>(
      () => _i292.HealthService(gh<_i571.DioClient>()),
    );
    gh.lazySingleton<_i24.ClassificationDataSource>(
      () => _i24.ClassificationDataSource(gh<_i571.DioClient>()),
    );
    gh.lazySingleton<_i1073.DesignDataSource>(
      () => _i1073.DesignDataSource(gh<_i571.DioClient>()),
    );
    gh.lazySingleton<_i281.FurnitureDataSource>(
      () => _i281.FurnitureDataSource(gh<_i571.DioClient>()),
    );
    gh.factory<_i735.ProfileCubit>(
      () => _i735.ProfileCubit(gh<_i687.ProfileRepository>()),
    );
    gh.lazySingleton<_i55.ClassificationRepository>(
      () => _i787.ClassificationRepositoryImp(
        gh<_i24.ClassificationDataSource>(),
      ),
    );
    gh.lazySingleton<_i248.DesignRepository>(
      () => _i959.DesignRepositoryImp(gh<_i1073.DesignDataSource>()),
    );
    gh.lazySingleton<_i249.FurnitureRepository>(
      () => _i533.FurnitureRepositoryImp(gh<_i281.FurnitureDataSource>()),
    );
    gh.factory<_i767.DesignCubit>(
      () => _i767.DesignCubit(
        gh<_i248.DesignRepository>(),
        gh<_i206.AndroidMediaService>(),
        options: gh<_i52.DesignOptionsSource>(),
      ),
    );
    gh.factory<_i1037.ClassificationCubit>(
      () => _i1037.ClassificationCubit(
        gh<_i55.ClassificationRepository>(),
        gh<_i206.AndroidMediaService>(),
      ),
    );
    return this;
  }
}

class _$RegisterModule extends _i291.RegisterModule {}
