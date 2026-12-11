/// Форматування дат і грошових сум без сторонніх пакетів.
abstract final class Formatters {
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static const _fullMonths = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  /// `December 2026`.
  static String monthYear(DateTime d) => '${_fullMonths[d.month - 1]} ${d.year}';

  /// `Nov 13, 2026`.
  static String date(DateTime d) => '${_months[d.month - 1]} ${d.day}, ${d.year}';

  /// `$1,234.50` (копійки показуються лише якщо вони є).
  static String money(double value) {
    final negative = value < 0;
    final parts = value.abs().toStringAsFixed(2).split('.');
    final digits = parts[0];
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
    }
    final cents = parts[1] == '00' ? '' : '.${parts[1]}';
    return '${negative ? '-' : ''}\$$buffer$cents';
  }

  /// Підпис терміну відносно [now]: `Due today`, `Tomorrow`, `Overdue · Nov 5`.
  static String dueLabel(DateTime due, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(due.year, due.month, due.day);
    final diff = day.difference(today).inDays;
    if (diff == 0) return 'Due today';
    if (diff == 1) return 'Tomorrow';
    if (diff < 0) return 'Overdue · ${_months[due.month - 1]} ${due.day}';
    return 'Due ${_months[due.month - 1]} ${due.day}';
  }
}
