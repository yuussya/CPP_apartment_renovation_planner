import 'package:apartment_renovation_planner/data/models/renovation_task.dart';

import 'collection_provider.dart';

enum TaskSort {
  dueDate('Due date'),
  priority('Priority'),
  title('Title');

  const TaskSort(this.label);

  final String label;
}

/// Стан списку завдань: фільтр за статусом, пошук і сортування.
class TasksProvider extends CollectionProvider<RenovationTask> {
  TasksProvider(super.repository);

  String _query = '';
  TaskStatus? _statusFilter;
  TaskSort _sort = TaskSort.dueDate;

  String get query => _query;

  /// `null` — усі статуси.
  TaskStatus? get statusFilter => _statusFilter;
  TaskSort get sort => _sort;

  void setQuery(String value) {
    _query = value;
    notifyListeners();
  }

  void setStatusFilter(TaskStatus? value) {
    _statusFilter = value;
    notifyListeners();
  }

  void setSort(TaskSort value) {
    _sort = value;
    notifyListeners();
  }

  int countFor(TaskStatus? status) =>
      status == null ? items.length : items.where((t) => t.status == status).length;

  List<RenovationTask> forProject(String projectId) =>
      items.where((t) => t.projectId == projectId).toList();

  List<RenovationTask> get visible {
    final q = _query.trim().toLowerCase();
    final list = items
        .where((t) =>
            (_statusFilter == null || t.status == _statusFilter) &&
            (q.isEmpty || t.title.toLowerCase().contains(q)))
        .toList();
    list.sort((a, b) {
      final int result;
      switch (_sort) {
        case TaskSort.dueDate:
          result = a.dueDate.compareTo(b.dueDate);
        case TaskSort.priority:
          result = b.priority.index.compareTo(a.priority.index);
        case TaskSort.title:
          result = a.title.toLowerCase().compareTo(b.title.toLowerCase());
      }
      return result != 0
          ? result
          : a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
    return list;
  }

  /// Найближчі незавершені завдання (для дашборда).
  List<RenovationTask> upcoming({int limit = 4}) {
    final list = items.where((t) => !t.isDone).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return list.take(limit).toList();
  }

  int get inProgressCount =>
      items.where((t) => t.status == TaskStatus.inProgress).length;
}
