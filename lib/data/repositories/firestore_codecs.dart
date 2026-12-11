import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:apartment_renovation_planner/data/models/expense.dart';
import 'package:apartment_renovation_planner/data/models/project.dart';
import 'package:apartment_renovation_planner/data/models/room.dart';
import 'package:apartment_renovation_planner/data/models/renovation_task.dart';

/// Перетворення моделі у документ Firestore та назад.
abstract interface class FirestoreCodec<T> {
  T fromMap(String id, Map<String, dynamic> data);
  Map<String, dynamic> toMap(T item);
}

double _number(Object? value) => value is num ? value.toDouble() : 0;

String _text(Object? value) => value is String ? value : '';

String? _optionalText(Object? value) =>
    value is String && value.isNotEmpty ? value : null;

DateTime _date(Object? value) {
  if (value is Timestamp) return value.toDate();
  return DateTime.now();
}

T _enum<T extends Enum>(List<T> values, Object? name, T fallback) {
  for (final value in values) {
    if (value.name == name) return value;
  }
  return fallback;
}

class ProjectCodec implements FirestoreCodec<Project> {
  const ProjectCodec();

  @override
  Project fromMap(String id, Map<String, dynamic> data) {
    return Project(
      id: id,
      title: _text(data['title']),
      description: _text(data['description']),
      budget: _number(data['budget']),
      status: _enum(ProjectStatus.values, data['status'], ProjectStatus.planned),
      coverUrl: _optionalText(data['coverUrl']),
      coverPath: _optionalText(data['coverPath']),
    );
  }

  @override
  Map<String, dynamic> toMap(Project item) => {
        'title': item.title,
        'description': item.description,
        'budget': item.budget,
        'status': item.status.name,
        'coverUrl': item.coverUrl,
        'coverPath': item.coverPath,
      };
}

class TaskCodec implements FirestoreCodec<RenovationTask> {
  const TaskCodec();

  @override
  RenovationTask fromMap(String id, Map<String, dynamic> data) {
    return RenovationTask(
      id: id,
      title: _text(data['title']),
      status: _enum(TaskStatus.values, data['status'], TaskStatus.todo),
      priority: _enum(TaskPriority.values, data['priority'], TaskPriority.medium),
      dueDate: _date(data['dueDate']),
      projectId: _optionalText(data['projectId']),
      roomId: _optionalText(data['roomId']),
      notes: _text(data['notes']),
    );
  }

  @override
  Map<String, dynamic> toMap(RenovationTask item) => {
        'title': item.title,
        'status': item.status.name,
        'priority': item.priority.name,
        'dueDate': Timestamp.fromDate(item.dueDate),
        'projectId': item.projectId,
        'roomId': item.roomId,
        'notes': item.notes,
      };
}

class ExpenseCodec implements FirestoreCodec<Expense> {
  const ExpenseCodec();

  @override
  Expense fromMap(String id, Map<String, dynamic> data) {
    return Expense(
      id: id,
      title: _text(data['title']),
      category: _enum(ExpenseCategory.values, data['category'], ExpenseCategory.other),
      amount: _number(data['amount']),
      date: _date(data['date']),
      projectId: _optionalText(data['projectId']),
      notes: _text(data['notes']),
      receiptUrl: _optionalText(data['receiptUrl']),
      receiptPath: _optionalText(data['receiptPath']),
    );
  }

  @override
  Map<String, dynamic> toMap(Expense item) => {
        'title': item.title,
        'category': item.category.name,
        'amount': item.amount,
        'date': Timestamp.fromDate(item.date),
        'projectId': item.projectId,
        'notes': item.notes,
        'receiptUrl': item.receiptUrl,
        'receiptPath': item.receiptPath,
      };
}

class RoomCodec implements FirestoreCodec<Room> {
  const RoomCodec();

  @override
  Room fromMap(String id, Map<String, dynamic> data) {
    return Room(
      id: id,
      name: _text(data['name']),
      type: _enum(RoomType.values, data['type'], RoomType.other),
      areaM2: _number(data['areaM2']),
      projectId: _optionalText(data['projectId']),
      notes: _text(data['notes']),
    );
  }

  @override
  Map<String, dynamic> toMap(Room item) => {
        'name': item.name,
        'type': item.type.name,
        'areaM2': item.areaM2,
        'projectId': item.projectId,
        'notes': item.notes,
      };
}
