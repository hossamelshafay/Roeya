import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:roeya/core/utils/image_payload.dart';
import 'package:roeya/features/design/domain/entities/design_input.dart';
import 'package:roeya/features/design/domain/entities/design_result.dart';
import 'package:roeya/features/projects/data/repos/local_project_repo.dart';
import 'package:roeya/features/furniture/data/data_sources/planner_store.dart';
import 'package:roeya/features/furniture/domain/entities/furniture_catalog.dart';

class _User extends Fake implements User {
  _User(this.uid);
  @override
  final String uid;
  @override
  bool get emailVerified => true;
  @override
  String? get phoneNumber => null;
}

class _Auth extends Fake implements FirebaseAuth {
  @override
  User? currentUser = _User('alice');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('roeya/projects');
  final files = <String, Uint8List>{};
  late _Auth auth;
  late SharedPreferences prefs;
  setUp(() async {
    files.clear();
    auth = _Auth();
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          final args = Map<Object?, Object?>.from(call.arguments as Map);
          final prefix = '${args['owner']}/${args['id']}/';
          final key = '$prefix${args['part']}';
          switch (call.method) {
            case 'write':
              files[key] = Uint8List.fromList(args['bytes'] as Uint8List);
              return true;
            case 'read':
              return files[key];
            case 'list':
              return files.keys
                  .where((key) => key.startsWith('${args['owner']}/'))
                  .map((key) => key.split('/')[1])
                  .toSet()
                  .toList();
            case 'delete':
              files.removeWhere((key, value) => key.startsWith(prefix));
              return true;
          }
          throw PlatformException(code: 'unsupported');
        });
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  test(
    'account-owned project survives repository restart, edits and deletion',
    () async {
      final first = LocalProjectRepository(auth, prefs);
      final reference = ImagePayload(
        Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10, 2]),
      );
      final input = DesignInput(
        type: ProjectType.residential,
        style: 'Modern',
        fields: {DesignField.name: 'مشروعي', DesignField.space: 'Living room'},
        palette: [],
        images: {DesignImageRole.reference: reference},
      );
      final image = ImagePayload(
        Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10, 1]),
      );
      final result = DesignResult(
        conceptAvailable: true,
        fallbackConcept: false,
        brief: 'Room',
        direction: '',
        mood: '',
        palette: [],
        materials: [],
        furniture: [],
        lighting: [],
        layout: [],
        status: DesignImageStatus.ready,
        image: image,
      );
      await first.saveDesign(input, result);
      final restarted = LocalProjectRepository(auth, prefs);
      final project = (await restarted.watchProjects().first).single;
      expect(project.title, 'مشروعي');
      expect((await restarted.image(project))!.bytes, image.bytes);
      expect(
        (await restarted.references(project))[DesignImageRole.reference]!.bytes,
        reference.bytes,
      );
      await restarted.update(project, title: 'Updated', favorite: true);
      final updated = (await restarted.watchProjects().first).single;
      expect(updated.title, 'Updated');
      expect(updated.favorite, isTrue);
      auth.currentUser = _User('bob');
      expect(await restarted.watchProjects().first, isEmpty);
      await expectLater(restarted.image(project), throwsStateError);
      auth.currentUser = _User('alice');
      await restarted.delete(updated);
      expect(await restarted.watchProjects().first, isEmpty);
    },
  );

  test('failed writes never report a saved design', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          channel,
          (_) async => throw PlatformException(code: 'disk_full'),
        );
    final repository = LocalProjectRepository(auth, prefs);
    final input = DesignInput(
      type: ProjectType.residential,
      style: null,
      fields: {DesignField.space: 'Room'},
      palette: [],
      images: {},
    );
    const result = DesignResult(
      conceptAvailable: true,
      fallbackConcept: true,
      brief: 'Room',
      direction: '',
      mood: '',
      palette: [],
      materials: [],
      furniture: [],
      lighting: [],
      layout: [],
      status: DesignImageStatus.failed,
    );
    await expectLater(
      repository.saveDesign(input, result),
      throwsA(isA<PlatformException>()),
    );
  });

  test('planner restores exact budgets and isolates user accounts', () async {
    final alice = PlannerStore(prefs, 'alice');
    await alice.write([
      const FurniturePlannerItem(
        id: '00123',
        title: 'Chair',
        price: 12.5,
        estimated: false,
        quantity: 3,
      ),
    ]);
    final restored = PlannerStore(prefs, 'alice').read().single;
    expect(restored.id, '00123');
    expect(restored.price * restored.quantity, 37.5);
    expect(PlannerStore(prefs, 'bob').read(), isEmpty);
    expect(() => PlannerStore(prefs, null).read(), throwsStateError);
  });
}
