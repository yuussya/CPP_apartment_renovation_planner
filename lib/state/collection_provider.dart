import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:apartment_renovation_planner/core/config/app_config.dart';
import 'package:apartment_renovation_planner/data/repositories/entity_repository.dart';

enum LoadStatus { initial, loading, loaded, error }

/// Помилка роботи з даними з текстом, зрозумілим користувачу.
class DataException implements Exception {
  const DataException(this.message);

  final String message;

  @override
  String toString() => 'DataException: $message';
}

/// Базова модель стану списку об'єктів (Provider + ChangeNotifier).
/// Дані читаються через потік [EntityRepository.watchAll] (Firestore
/// snapshots), тому список оновлюється в реальному часі, а зміни
/// виконуються лише через [EntityRepository].
abstract class CollectionProvider<T extends Entity> extends ChangeNotifier {
  CollectionProvider(this.repository);

  final EntityRepository<T> repository;

  LoadStatus _status = LoadStatus.initial;
  String? _error;
  List<T> _items = const [];
  StreamSubscription<List<T>>? _subscription;
  Completer<void>? _firstEvent;

  LoadStatus get status => _status;
  String? get error => _error;
  bool get isLoading =>
      _status == LoadStatus.loading || _status == LoadStatus.initial;
  bool get hasError => _status == LoadStatus.error;
  List<T> get items => _items;

  T? byId(String? id) {
    if (id == null) return null;
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// Підписується на колекцію й чекає перші дані. Повторні виклики
  /// ігноруються, якщо підписка вже працює (крім [force], наприклад для
  /// кнопки «Retry»).
  Future<void> load({bool force = false}) async {
    if (_status == LoadStatus.loading) return;
    if (_status == LoadStatus.loaded && !force) return;
    await _cancel();
    _status = LoadStatus.loading;
    _error = null;
    notifyListeners();

    final first = Completer<void>();
    _firstEvent = first;
    _subscription = repository.watchAll().listen(
      (list) {
        AppLog.d('$runtimeType: received ${list.length} items');
        _items = list;
        _status = LoadStatus.loaded;
        _error = null;
        notifyListeners();
        if (!first.isCompleted) first.complete();
      },
      onError: (Object error) {
        AppLog.d('$runtimeType: stream error $error');
        _status = LoadStatus.error;
        _error = 'Could not load the data. Check your connection and try again.';
        notifyListeners();
        if (!first.isCompleted) first.complete();
      },
    );
    await first.future;
  }

  Future<void> add(T item) async {
    await _guard(() => repository.create(item));
    _upsert(item);
  }

  Future<void> update(T item) async {
    await _guard(() => repository.update(item));
    _upsert(item);
  }

  Future<void> remove(String id) async {
    await _guard(() => repository.delete(id));
    _items = [for (final e in _items) if (e.id != id) e];
    notifyListeners();
  }

  /// Очищує кешовані дані й зупиняє підписку (наприклад, при виході з
  /// облікового запису).
  void reset() {
    _cancel();
    _status = LoadStatus.initial;
    _error = null;
    _items = const [];
    notifyListeners();
  }

  @override
  void dispose() {
    _cancel();
    super.dispose();
  }

  Future<void> _cancel() async {
    final first = _firstEvent;
    if (first != null && !first.isCompleted) first.complete();
    _firstEvent = null;
    final subscription = _subscription;
    _subscription = null;
    await subscription?.cancel();
  }

  /// Потік уже міг доставити цей запис; вставляємо без дублювання.
  void _upsert(T item) {
    final exists = _items.any((e) => e.id == item.id);
    _items = exists
        ? [for (final e in _items) e.id == item.id ? item : e]
        : [..._items, item];
    notifyListeners();
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      throw const DataException('Could not save the changes. Please try again.');
    }
  }
}
