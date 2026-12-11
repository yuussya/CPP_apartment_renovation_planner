import 'package:apartment_renovation_planner/data/models/project.dart';

import 'collection_provider.dart';

/// Стан списку проєктів: пошук і фільтр за статусом.
class ProjectsProvider extends CollectionProvider<Project> {
  ProjectsProvider(super.repository);

  String _query = '';
  ProjectStatus? _statusFilter;

  String get query => _query;

  /// `null` — усі статуси.
  ProjectStatus? get statusFilter => _statusFilter;

  void setQuery(String value) {
    _query = value;
    notifyListeners();
  }

  void setStatusFilter(ProjectStatus? value) {
    _statusFilter = value;
    notifyListeners();
  }

  List<Project> get visible {
    final q = _query.trim().toLowerCase();
    final list = items
        .where((p) =>
            (_statusFilter == null || p.status == _statusFilter) &&
            (q.isEmpty || p.title.toLowerCase().contains(q)))
        .toList();
    list.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    return list;
  }

  int countFor(ProjectStatus? status) =>
      status == null ? items.length : items.where((p) => p.status == status).length;

  double get totalBudget => items.fold(0, (sum, p) => sum + p.budget);
}
