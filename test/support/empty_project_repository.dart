import 'package:roeya/features/projects/data/repos/project_repo.dart';
import 'package:roeya/features/projects/domain/entities/saved_project.dart';

/// Empty isolated navigation fixture; never registered by the application.
class EmptyProjectRepository implements ProjectRepository {
  @override
  Stream<List<SavedProject>> watchProjects() => Stream.value([]);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
