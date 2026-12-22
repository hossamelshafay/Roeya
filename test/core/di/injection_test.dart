import 'package:flutter_test/flutter_test.dart';
import 'package:roeya/app/di/injection.dart';
import 'package:roeya/core/network/dio_client.dart';
import 'package:roeya/core/network/health_service.dart';
import 'package:roeya/app/routing/app_router.dart';
import 'package:roeya/features/furniture/data/repos/planner_repo.dart';
import 'package:roeya/features/furniture/presentation/manager/furniture_cubit.dart';
import 'package:roeya/features/furniture/presentation/manager/visual_search_cubit.dart';
import 'package:roeya/features/settings/data/repos/settings_repo.dart';
import 'package:roeya/features/settings/data/repos/settings_repo_impl.dart';
import 'package:roeya/features/settings/presentation/manager/app_settings_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'generated graph resolves foundation without invoking Firebase or HTTP',
    () async {
      SharedPreferences.setMockInitialValues({});
      await configureDependencies();
      expect(sl<SettingsRepository>(), isA<SettingsRepositoryImp>());
      expect(sl<AppSettingsCubit>(), same(sl<AppSettingsCubit>()));
      expect(sl<DioClient>(), same(sl<DioClient>()));
      expect(sl<HealthService>(), isA<HealthService>());
      expect(sl.isRegistered<AppRouter>(), isTrue);
      expect(sl.isRegistered<PlannerRepository>(), isTrue);
      expect(sl.isRegistered<FurnitureCubit>(), isTrue);
      final first = sl<VisualSearchCubit>();
      final second = sl<VisualSearchCubit>();
      expect(first, isNot(same(second)));
      await first.close();
      await second.close();
      await sl.reset(dispose: true);
      expect(sl.isRegistered<AppSettingsCubit>(), isFalse);
    },
  );
}
