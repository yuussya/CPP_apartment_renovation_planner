/// Генерує локально унікальні ідентифікатори документів.
abstract final class IdGenerator {
  static int _counter = 0;

  static String next(String prefix) {
    _counter++;
    return '$prefix-${DateTime.now().microsecondsSinceEpoch}-$_counter';
  }
}
