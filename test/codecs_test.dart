import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:apartment_renovation_planner/data/models/expense.dart';
import 'package:apartment_renovation_planner/data/models/project.dart';
import 'package:apartment_renovation_planner/data/models/renovation_task.dart';
import 'package:apartment_renovation_planner/data/models/room.dart';
import 'package:apartment_renovation_planner/data/repositories/firestore_codecs.dart';

void main() {
  group('ProjectCodec', () {
    const codec = ProjectCodec();

    test('round trip keeps all fields', () {
      const project = Project(
        id: 'p1',
        title: 'Kitchen Remodel',
        description: 'New cabinets',
        budget: 12000,
        status: ProjectStatus.inProgress,
        coverUrl: 'https://example.com/cover.jpg',
        coverPath: 'users/u1/projects/p1/cover.jpg',
      );
      final restored = codec.fromMap('p1', codec.toMap(project));
      expect(restored.title, project.title);
      expect(restored.budget, 12000);
      expect(restored.status, ProjectStatus.inProgress);
      expect(restored.coverUrl, project.coverUrl);
      expect(restored.coverPath, project.coverPath);
    });

    test('tolerates missing and unknown values', () {
      final restored = codec.fromMap('p2', {'status': 'archived', 'budget': 5});
      expect(restored.title, '');
      expect(restored.status, ProjectStatus.planned);
      expect(restored.budget, 5);
      expect(restored.coverUrl, isNull);
    });
  });

  group('TaskCodec', () {
    const codec = TaskCodec();

    test('stores the due date as a Firestore Timestamp', () {
      final task = RenovationTask(
        id: 't1',
        title: 'Install tiles',
        status: TaskStatus.inProgress,
        priority: TaskPriority.high,
        dueDate: DateTime(2026, 12, 20),
        projectId: 'p1',
      );
      final map = codec.toMap(task);
      expect(map['dueDate'], isA<Timestamp>());
      expect(map['status'], 'inProgress');

      final restored = codec.fromMap('t1', map);
      expect(restored.dueDate, DateTime(2026, 12, 20));
      expect(restored.priority, TaskPriority.high);
      expect(restored.projectId, 'p1');
    });
  });

  group('ExpenseCodec', () {
    const codec = ExpenseCodec();

    test('round trip keeps amount and category', () {
      final expense = Expense(
        id: 'e1',
        title: 'Tiles',
        category: ExpenseCategory.materials,
        amount: 1850.5,
        date: DateTime(2026, 11, 2),
      );
      final restored = codec.fromMap('e1', codec.toMap(expense));
      expect(restored.amount, 1850.5);
      expect(restored.category, ExpenseCategory.materials);
      expect(restored.date, DateTime(2026, 11, 2));
      expect(restored.projectId, isNull);
    });
  });

  group('RoomCodec', () {
    test('round trip keeps type, area and project', () {
      const codec = RoomCodec();
      const room = Room(
        id: 'r1',
        name: 'Bathroom',
        type: RoomType.bathroom,
        areaM2: 8.2,
        projectId: 'p1',
      );
      final restored = codec.fromMap('r1', codec.toMap(room));
      expect(restored.type, RoomType.bathroom);
      expect(restored.areaM2, 8.2);
      expect(restored.projectId, 'p1');
    });
  });
}
