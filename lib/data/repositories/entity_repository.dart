import 'dart:async';

/// Об'єкт даних із унікальним ідентифікатором.
abstract interface class Entity {
  String get id;
}

/// Контракт репозиторію колекції об'єктів. Провайдери стану та екрани
/// залежать лише від цього інтерфейсу, а не від Firestore.
abstract interface class EntityRepository<T extends Entity> {
  /// Одноразове читання всієї колекції.
  Future<List<T>> fetchAll();

  /// Потік актуального вмісту колекції: нове значення надходить після
  /// кожної зміни даних (синхронізація в реальному часі).
  Stream<List<T>> watchAll();

  Future<void> create(T item);
  Future<void> update(T item);
  Future<void> delete(String id);
}

/// Реалізація в пам'яті (для тестів і роботи без мережі).
class InMemoryRepository<T extends Entity> implements EntityRepository<T> {
  InMemoryRepository([List<T> seed = const []]) : _items = List<T>.of(seed);

  final List<T> _items;
  final _changes = StreamController<List<T>>.broadcast(sync: true);

  @override
  Future<List<T>> fetchAll() async => List<T>.of(_items);

  @override
  Stream<List<T>> watchAll() => Stream<List<T>>.multi((controller) {
        controller.add(List<T>.of(_items));
        final subscription = _changes.stream.listen(controller.add);
        controller.onCancel = subscription.cancel;
      });

  @override
  Future<void> create(T item) async {
    _items.add(item);
    _emit();
  }

  @override
  Future<void> update(T item) async {
    final index = _items.indexWhere((e) => e.id == item.id);
    if (index == -1) throw StateError('Item ${item.id} not found');
    _items[index] = item;
    _emit();
  }

  @override
  Future<void> delete(String id) async {
    _items.removeWhere((e) => e.id == id);
    _emit();
  }

  void _emit() => _changes.add(List<T>.of(_items));
}
