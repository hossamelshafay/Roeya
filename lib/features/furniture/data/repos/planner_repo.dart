import '../../domain/entities/furniture_catalog.dart';

abstract interface class PlannerRepository {
  List<FurniturePlannerItem> read();
  Future<void> write(List<FurniturePlannerItem> items);
}
