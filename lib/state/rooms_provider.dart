import 'package:apartment_renovation_planner/data/models/room.dart';

import 'collection_provider.dart';

/// Стан списку кімнат: пошук і фільтр за типом.
class RoomsProvider extends CollectionProvider<Room> {
  RoomsProvider(super.repository);

  String _query = '';
  RoomType? _typeFilter;

  String get query => _query;

  /// `null` — усі типи.
  RoomType? get typeFilter => _typeFilter;

  void setQuery(String value) {
    _query = value;
    notifyListeners();
  }

  void setTypeFilter(RoomType? value) {
    _typeFilter = value;
    notifyListeners();
  }

  List<Room> get visible {
    final q = _query.trim().toLowerCase();
    final list = items
        .where((r) =>
            (_typeFilter == null || r.type == _typeFilter) &&
            (q.isEmpty || r.name.toLowerCase().contains(q)))
        .toList();
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  int countFor(RoomType? type) =>
      type == null ? items.length : items.where((r) => r.type == type).length;

  List<Room> forProject(String projectId) =>
      items.where((r) => r.projectId == projectId).toList();

  double get totalArea => items.fold(0, (sum, r) => sum + r.areaM2);
}
