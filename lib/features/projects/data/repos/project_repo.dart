import 'package:roeya/features/design/domain/entities/design_input.dart';
import 'package:roeya/features/design/domain/entities/design_result.dart';
import 'package:roeya/features/furniture/domain/entities/furniture_catalog.dart';
import 'package:roeya/features/projects/domain/entities/saved_project.dart';
import 'package:roeya/core/utils/image_payload.dart';

abstract class ProjectRepository {
  Stream<List<SavedProject>> watchProjects();
  Future<void> saveDesign(DesignInput input, DesignResult result);
  Future<void> update(SavedProject project, {String? title, bool? favorite});
  Future<void> delete(SavedProject project);
  Future<void> deleteAllForOwner(String uid);
  Future<ImagePayload?> image(SavedProject project);
  Future<Map<DesignImageRole, ImagePayload>> references(SavedProject project);
  Stream<List<FurniturePlannerItem>> watchPlanner();
  Future<void> savePlanner(List<FurniturePlannerItem> items);
}
