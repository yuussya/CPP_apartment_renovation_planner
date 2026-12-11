import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:apartment_renovation_planner/data/models/expense.dart';
import 'package:apartment_renovation_planner/data/models/project.dart';
import 'package:apartment_renovation_planner/data/models/renovation_task.dart';
import 'package:apartment_renovation_planner/data/models/room.dart';
import 'package:apartment_renovation_planner/data/seed/demo_data.dart';
import 'package:apartment_renovation_planner/data/repositories/entity_repository.dart';
import 'package:apartment_renovation_planner/data/repositories/storage_repository.dart';
import 'package:apartment_renovation_planner/state/collection_provider.dart';
import 'package:apartment_renovation_planner/state/editor_provider.dart';
import 'package:apartment_renovation_planner/state/expenses_provider.dart';
import 'package:apartment_renovation_planner/state/demo_seed_provider.dart';
import 'package:apartment_renovation_planner/state/projects_provider.dart';
import 'package:apartment_renovation_planner/state/rooms_provider.dart';
import 'package:apartment_renovation_planner/state/tasks_provider.dart';

class _FailingRepository implements EntityRepository<Project> {
  @override
  Future<List<Project>> fetchAll() async => throw Exception('offline');
  @override
  Stream<List<Project>> watchAll() => Stream.error(Exception('offline'));
  @override
  Future<void> create(Project item) async => throw Exception('offline');
  @override
  Future<void> update(Project item) async => throw Exception('offline');
  @override
  Future<void> delete(String id) async => throw Exception('offline');
}

class _FakeStorage implements StorageRepository {
  final uploaded = <String>[];
  final deleted = <String>[];
  bool fail = false;

  @override
  Future<String> uploadImage(String path, PickedImage image) async {
    if (fail) throw const StorageException('upload failed');
    uploaded.add(path);
    return 'https://files.example.com/$path';
  }

  @override
  Future<void> delete(String path) async => deleted.add(path);
}

PickedImage _image([int size = 10]) => PickedImage(
      bytes: Uint8List(size),
      contentType: 'image/png',
      name: 'cover.png',
    );

const _kitchen = Project(id: 'p1', title: 'Kitchen', budget: 1000);
const _bath = Project(
  id: 'p2',
  title: 'Bathroom',
  budget: 500,
  status: ProjectStatus.inProgress,
);

void main() {
  group('CollectionProvider (ProjectsProvider)', () {
    test('loads data from the repository and notifies listeners', () async {
      final provider =
          ProjectsProvider(InMemoryRepository<Project>([_kitchen, _bath]));
      final statuses = <LoadStatus>[];
      provider.addListener(() => statuses.add(provider.status));

      expect(provider.status, LoadStatus.initial);
      await provider.load();

      expect(statuses, [LoadStatus.loading, LoadStatus.loaded]);
      expect(provider.items.length, 2);
      expect(provider.totalBudget, 1500);
    });

    test('failed load switches to the error state; retry is possible', () async {
      final provider = ProjectsProvider(_FailingRepository());
      await provider.load();
      expect(provider.hasError, isTrue);
      expect(provider.error, isNotNull);
    });

    test('add, update and remove modify the cached list', () async {
      final provider = ProjectsProvider(InMemoryRepository<Project>());
      await provider.load();
      await provider.add(_kitchen);
      await provider.update(_kitchen.copyWith(title: 'Big Kitchen'));
      expect(provider.byId('p1')?.title, 'Big Kitchen');
      await provider.remove('p1');
      expect(provider.items, isEmpty);
    });

    test('failed save throws DataException and keeps the list', () async {
      final provider = ProjectsProvider(_FailingRepository());
      expect(() => provider.add(_kitchen), throwsA(isA<DataException>()));
      expect(provider.items, isEmpty);
    });

    test('reset clears cached data', () async {
      final provider = ProjectsProvider(InMemoryRepository<Project>([_kitchen]));
      await provider.load();
      provider.reset();
      expect(provider.status, LoadStatus.initial);
      expect(provider.items, isEmpty);
    });

    test('filters projects by status and search query', () async {
      final provider =
          ProjectsProvider(InMemoryRepository<Project>([_kitchen, _bath]));
      await provider.load();
      provider.setStatusFilter(ProjectStatus.inProgress);
      expect(provider.visible.map((p) => p.id), ['p2']);
      provider.setStatusFilter(null);
      provider.setQuery('kit');
      expect(provider.visible.map((p) => p.id), ['p1']);
    });
  });

  group('TasksProvider', () {
    final tasks = [
      RenovationTask(
        id: 't1',
        title: 'B task',
        status: TaskStatus.todo,
        priority: TaskPriority.low,
        dueDate: DateTime(2026, 12, 2),
      ),
      RenovationTask(
        id: 't2',
        title: 'A task',
        status: TaskStatus.done,
        priority: TaskPriority.high,
        dueDate: DateTime(2026, 12, 5),
        projectId: 'p1',
      ),
    ];

    test('filters and sorts', () async {
      final provider = TasksProvider(InMemoryRepository(tasks));
      await provider.load();
      expect(provider.visible.first.id, 't1');
      provider.setSort(TaskSort.priority);
      expect(provider.visible.first.id, 't2');
      provider.setSort(TaskSort.title);
      expect(provider.visible.first.title, 'A task');
      provider.setStatusFilter(TaskStatus.done);
      expect(provider.visible.length, 1);
      expect(provider.forProject('p1').length, 1);
    });
  });

  group('ExpensesProvider', () {
    test('calculates totals', () async {
      final provider = ExpensesProvider(
        InMemoryRepository([
          Expense(
            id: 'e1',
            title: 'Tiles',
            category: ExpenseCategory.materials,
            amount: 100,
            date: DateTime(2026, 11, 1),
            projectId: 'p1',
          ),
          Expense(
            id: 'e2',
            title: 'Worker',
            category: ExpenseCategory.labor,
            amount: 250,
            date: DateTime(2026, 11, 3),
          ),
        ]),
      );
      await provider.load();
      expect(provider.total, 350);
      expect(provider.totalForProject('p1'), 100);
      provider.setCategory(ExpenseCategory.labor);
      expect(provider.visible.single.id, 'e2');
    });
  });

  group('ProjectEditorProvider', () {
    late ProjectsProvider projects;
    late _FakeStorage storage;
    late ProjectEditorProvider editor;

    setUp(() async {
      projects = ProjectsProvider(InMemoryRepository<Project>([_kitchen]));
      await projects.load();
      storage = _FakeStorage();
      editor = ProjectEditorProvider(projects, storage, () => 'user-1');
    });

    test('uploads the cover and stores its URL in the project', () async {
      final ok = await editor.saveProject(_bath, isNew: true, cover: _image());
      expect(ok, isTrue);
      expect(editor.status, EditorStatus.success);
      expect(storage.uploaded.single, 'users/user-1/projects/p2/cover.png');
      final saved = projects.byId('p2')!;
      expect(saved.coverUrl, contains('users/user-1/projects/p2/cover.png'));
      expect(saved.coverPath, 'users/user-1/projects/p2/cover.png');
    });

    test('upload failure reports an error and does not save the project',
        () async {
      storage.fail = true;
      final ok = await editor.saveProject(_bath, isNew: true, cover: _image());
      expect(ok, isFalse);
      expect(editor.status, EditorStatus.error);
      expect(editor.error, 'upload failed');
      expect(projects.byId('p2'), isNull);
    });

    test('rejects images larger than 5 MB', () async {
      final ok = await editor.saveProject(
        _bath,
        isNew: true,
        cover: _image(ProjectEditorProvider.maxImageBytes + 1),
      );
      expect(ok, isFalse);
      expect(storage.uploaded, isEmpty);
    });

    test('removing the cover deletes the file from storage', () async {
      const withCover = Project(
        id: 'p3',
        title: 'Hall',
        budget: 1,
        coverUrl: 'https://x/y.png',
        coverPath: 'users/user-1/projects/p3/cover.png',
      );
      await projects.add(withCover);
      final ok = await editor.saveProject(
        withCover,
        isNew: false,
        previous: withCover,
        removeCover: true,
      );
      expect(ok, isTrue);
      expect(projects.byId('p3')!.coverUrl, isNull);
      expect(storage.deleted, ['users/user-1/projects/p3/cover.png']);
    });

    test('deleteProject removes the document and the file', () async {
      const withCover = Project(
        id: 'p4',
        title: 'Hall',
        budget: 1,
        coverPath: 'users/user-1/projects/p4/cover.png',
      );
      await projects.add(withCover);
      expect(await editor.deleteProject(withCover), isTrue);
      expect(projects.byId('p4'), isNull);
      expect(storage.deleted.single, withCover.coverPath);
    });
  });

  group('Real-time updates', () {
    test('provider receives changes made directly in the repository', () async {
      final repo = InMemoryRepository<Project>([_kitchen]);
      final provider = ProjectsProvider(repo);
      await provider.load();
      expect(provider.items.length, 1);

      await repo.create(_bath);
      await Future<void>.delayed(Duration(milliseconds: 50));
      expect(provider.items.length, 2);
      await repo.delete('p1');
      await Future<void>.delayed(Duration(milliseconds: 50));
      expect(provider.items.map((p) => p.id), ['p2']);
    });
  });

  group('RoomsProvider', () {
    test('filters by type and calculates area', () async {
      final provider = RoomsProvider(
        InMemoryRepository([
          const Room(id: 'r1', name: 'Kitchen', type: RoomType.kitchen, areaM2: 10),
          const Room(id: 'r2', name: 'Bath', type: RoomType.bathroom, areaM2: 5.5),
        ]),
      );
      await provider.load();
      expect(provider.totalArea, 15.5);
      provider.setTypeFilter(RoomType.bathroom);
      expect(provider.visible.single.id, 'r2');
    });
  });

  group('DemoSeedProvider', () {
    test('loads demo data into all collections and clears it again', () async {
      final projects = ProjectsProvider(InMemoryRepository<Project>());
      final rooms = RoomsProvider(InMemoryRepository<Room>());
      final tasks = TasksProvider(InMemoryRepository<RenovationTask>());
      final expenses = ExpensesProvider(InMemoryRepository<Expense>());
      final seed = DemoSeedProvider(
        projects: projects,
        rooms: rooms,
        tasks: tasks,
        expenses: expenses,
      );
      await projects.load();
      await rooms.load();
      await tasks.load();
      await expenses.load();
      expect(seed.isEmpty, isTrue);

      expect(await seed.load(), isTrue);
      for (var i = 0; i < 50 && (projects.items.length < 4 || rooms.items.length < 6 || tasks.items.length < 18 || expenses.items.length < 10); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(projects.items, isNotEmpty);
      expect(rooms.items, isNotEmpty);
      expect(tasks.items, isNotEmpty);
      expect(expenses.items, isNotEmpty);
      expect(seed.hasDemoData, isTrue);

      // Повторне завантаження не створює дублікатів.
      await Future<void>.delayed(const Duration(milliseconds: 100));
      final count = tasks.items.length;
      await seed.load();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(tasks.items.length, count);

      expect(DemoData.isDemoId(tasks.items.first.id), isTrue);
      expect(await seed.clear(), isTrue);
      for (var i = 0; i < 100 && !seed.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(seed.isEmpty, isTrue);
    });
  });
}
