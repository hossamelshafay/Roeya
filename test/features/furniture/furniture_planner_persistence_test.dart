import 'package:roeya/core/utils/request_cancellation.dart';

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:roeya/features/furniture/data/repos/furniture_repo.dart';
import 'package:roeya/features/furniture/data/data_sources/planner_store.dart';
import 'package:roeya/features/furniture/domain/entities/furniture_catalog.dart';
import 'package:roeya/features/furniture/presentation/manager/furniture_cubit.dart';

class _PendingCatalog extends Fake implements FurnitureRepository {
  final pending = Completer<List<FurnitureCategory>>();
  @override
  Future<List<FurnitureCategory>> categories(RequestCancellation token) =>
      pending.future;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'planner persistence does not clear an active request loading state',
    () async {
      SharedPreferences.setMockInitialValues({});
      final store = PlannerStore(
        await SharedPreferences.getInstance(),
        'alice',
      );
      final repository = _PendingCatalog();
      final cubit = FurnitureCubit(repository, plannerStore: store);
      addTearDown(cubit.close);
      final loading = cubit.load();
      expect(cubit.state.work, FurnitureWork.catalog);
      cubit.addProductToPlanner(
        const FurnitureProduct('00123', 'Chair', '', 12.5, '', ''),
      );
      cubit.changePlannerQuantity('00123', 2);
      await cubit.persistPlanner();
      expect(cubit.state.work, FurnitureWork.catalog);
      expect(store.read().single.quantity, 3);
      expect(cubit.state.catalogTotal, 37.5);
      repository.pending.complete([]);
      await loading;
      expect(cubit.state.work, FurnitureWork.idle);
    },
  );
}
