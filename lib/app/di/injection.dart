import '../../features/settings/data/data_sources/account_cleanup_source.dart';
import '../../features/settings/data/data_sources/firebase_account_source.dart';

import 'package:roeya/features/furniture/presentation/manager/visual_search_cubit.dart';
import 'package:roeya/core/services/android_media_service.dart';
import 'package:roeya/features/furniture/data/repos/furniture_repo.dart';
import 'package:roeya/features/furniture/data/repos/planner_repo.dart';
import 'package:roeya/features/furniture/presentation/manager/furniture_cubit.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/feature_flags.dart';
import '../../features/auth/presentation/manager/session_cubit.dart';
import '../../features/projects/data/data_sources/private_project_media.dart';
import '../../features/projects/data/data_sources/firestore_project_source.dart';
import '../../features/projects/data/data_sources/firebase_project_owner_source.dart';
import '../../features/projects/data/repos/firebase_project_repo.dart';
import '../../features/projects/data/repos/local_project_repo.dart';
import '../../features/projects/data/repos/project_repo.dart';
import '../../features/projects/presentation/manager/projects_cubit.dart';
import '../../features/settings/data/repos/account_repo.dart';
import '../../features/settings/data/repos/account_repo_impl.dart';
import '../../features/settings/presentation/manager/account_action_cubit.dart';
import '../../features/settings/presentation/manager/server_check_cubit.dart';
import '../../core/network/health_service.dart';
import '../routing/app_router.dart';
import 'injection.config.dart';

final GetIt sl = GetIt.instance;

@InjectableInit(
  initializerName: 'init',
  preferRelativeImports: true,
  asExtension: true,
)
Future<void> configureDependencies({GetIt? locator}) async {
  final services = locator ?? sl;
  await services.init();

  services.registerLazySingleton<ProjectRepository>(
    () => FeatureFlags.projectSync
        ? FirebaseProjectRepository(
            services<FirestoreProjectSource>(),
            services<FirebaseProjectOwnerSource>(),
            PrivateProjectMedia(services<FirebaseAuth>()),
          )
        : LocalProjectRepository(
            services<FirebaseAuth>(),
            services<SharedPreferences>(),
          ),
  );
  services.registerLazySingleton<AccountRepository>(
    () => AccountRepositoryImpl(
      services<FirebaseAccountSource>(),
      services<ProjectRepository>(),
      AccountCleanupSource(
        services<SharedPreferences>(),
        () => services<FirebaseFirestore>(),
      ),
    ),
  );
  services.registerFactory(
    () => FurnitureCubit(
      services<FurnitureRepository>(),
      plannerStore: services<PlannerRepository>(),
    ),
  );
  services.registerFactory(
    () => VisualSearchCubit(
      services<FurnitureRepository>(),
      services<AndroidMediaService>(),
    ),
  );
  services.registerFactory(
    () => ProjectsCubit(
      services<ProjectRepository>(),
      media: services<AndroidMediaService>(),
    ),
  );
  services.registerFactory(
    () => AccountActionCubit(services<AccountRepository>()),
  );
  services.registerFactory(
    () => ServerCheckCubit(services<HealthService>().check),
  );
  services.registerLazySingleton(
    () => AppRouter(services<SessionCubit>(), services),
    dispose: (router) => router.dispose(),
  );
}
