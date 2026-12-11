import 'package:flutter/foundation.dart';

import 'package:apartment_renovation_planner/data/seed/demo_data.dart';

import 'expenses_provider.dart';
import 'projects_provider.dart';
import 'rooms_provider.dart';
import 'tasks_provider.dart';

/// Завантаження та видалення демонстраційних даних у Cloud Firestore.
/// Записи створюються через ті самі провайдери й репозиторії, що й дані
/// користувача, тому всі екрани одразу оновлюються через потоки Firestore.
class DemoSeedProvider extends ChangeNotifier {
  DemoSeedProvider({
    required this.projects,
    required this.rooms,
    required this.tasks,
    required this.expenses,
  });

  final ProjectsProvider projects;
  final RoomsProvider rooms;
  final TasksProvider tasks;
  final ExpensesProvider expenses;

  bool _busy = false;
  String? _error;

  bool get isBusy => _busy;
  String? get error => _error;

  /// Є хоча б один демо-запис.
  bool get hasDemoData =>
      projects.items.any((e) => DemoData.isDemoId(e.id)) ||
      rooms.items.any((e) => DemoData.isDemoId(e.id)) ||
      tasks.items.any((e) => DemoData.isDemoId(e.id)) ||
      expenses.items.any((e) => DemoData.isDemoId(e.id));

  /// Усі сутності порожні (перший вхід у новий акаунт).
  bool get isEmpty =>
      projects.items.isEmpty &&
      rooms.items.isEmpty &&
      tasks.items.isEmpty &&
      expenses.items.isEmpty;

  /// Записує демо-дані в Firestore. Повертає `true` при успіху.
  Future<bool> load() {
    return _run(() async {
      await _subscribeAll();
      if (hasDemoData) return;
      final data = DemoData.build(DateTime.now());
      await Future.wait([
        for (final item in data.projects) projects.add(item),
        for (final item in data.rooms) rooms.add(item),
      ]);
      await Future.wait([
        for (final item in data.tasks) tasks.add(item),
        for (final item in data.expenses) expenses.add(item),
      ]);
    });
  }

  /// Видаляє лише демо-записи (власні дані користувача не чіпає).
  Future<bool> clear() {
    return _run(() async {
      await _subscribeAll();
      await Future.wait([
        for (final e in projects.items.where((e) => DemoData.isDemoId(e.id)))
          projects.remove(e.id),
        for (final e in rooms.items.where((e) => DemoData.isDemoId(e.id)))
          rooms.remove(e.id),
        for (final e in tasks.items.where((e) => DemoData.isDemoId(e.id)))
          tasks.remove(e.id),
        for (final e in expenses.items.where((e) => DemoData.isDemoId(e.id)))
          expenses.remove(e.id),
      ]);
    });
  }

  Future<void> _subscribeAll() => Future.wait([
        projects.load(),
        rooms.load(),
        tasks.load(),
        expenses.load(),
      ]);

  Future<bool> _run(Future<void> Function() action) async {
    if (_busy) return false;
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (_) {
      _error = 'Could not update the demo data. Please try again.';
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }
}
