/// Локальна валідація полів форм. Кожен метод повертає текст помилки
/// або `null`, якщо значення коректне (контракт `FormFieldValidator`).
///
/// Увага: це лише перевірка введення на клієнті. Існування облікового
/// запису та правильність пароля перевіряє Firebase Authentication.
abstract final class Validators {
  static final RegExp _email =
      RegExp(r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9\-]+(\.[A-Za-z0-9\-]+)*\.[A-Za-z]{2,}$');
  static final RegExp _letter = RegExp(r'[A-Za-z]');
  static final RegExp _digit = RegExp(r'\d');

  static const int minPasswordLength = 8;

  static String? requiredField(String? value, [String message = 'This field is required']) {
    if (value == null || value.trim().isEmpty) return message;
    return null;
  }

  static String? name(String? value) {
    final error = requiredField(value, 'Enter your name');
    if (error != null) return error;
    final length = value!.trim().length;
    if (length < 2) return 'Name must be at least 2 characters';
    if (length > 50) return 'Name must be at most 50 characters';
    return null;
  }

  static String? email(String? value) {
    final error = requiredField(value, 'Enter your email');
    if (error != null) return error;
    if (!_email.hasMatch(value!.trim())) return 'Enter a valid email address';
    return null;
  }

  /// Поле пароля на екрані входу: лише «не порожній».
  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) return 'Enter your password';
    return null;
  }

  /// Політика пароля при реєстрації та зміні: ≥ 8 символів, літера і цифра.
  static String? newPassword(String? value) {
    if (value == null || value.isEmpty) return 'Enter a password';
    if (value.length < minPasswordLength) {
      return 'Use at least $minPasswordLength characters';
    }
    if (!_letter.hasMatch(value) || !_digit.hasMatch(value)) {
      return 'Use both letters and digits';
    }
    return null;
  }

  /// Необов'язковий новий пароль (профіль): порожнє значення допустиме.
  static String? optionalNewPassword(String? value) {
    if (value == null || value.isEmpty) return null;
    return newPassword(value);
  }

  static String? confirmPassword(String? value, String original) {
    if (value == null || value.isEmpty) return 'Repeat your password';
    if (value != original) return 'Passwords do not match';
    return null;
  }

  /// Порожнє значення допустиме; інакше потрібне коректне HTTPS-посилання.
  static String? optionalHttpsUrl(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final uri = Uri.tryParse(value.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return 'Enter a valid https:// link';
    }
    return null;
  }

  /// Назва об'єкта (проєкт, завдання, витрата): 2–60 символів.
  static String? title(String? value, [String empty = 'Enter a title']) {
    final error = requiredField(value, empty);
    if (error != null) return error;
    final length = value!.trim().length;
    if (length < 2) return 'Use at least 2 characters';
    if (length > 60) return 'Use at most 60 characters';
    return null;
  }

  /// Необов'язковий текст з обмеженням довжини.
  static String? optionalText(String? value, {int max = 300}) {
    if (value != null && value.trim().length > max) {
      return 'Use at most $max characters';
    }
    return null;
  }

  /// Перетворює введений рядок на число (кома або крапка як роздільник).
  static double? parseNumber(String? value) {
    if (value == null) return null;
    return double.tryParse(value.trim().replaceAll(',', '.'));
  }

  /// Число строго більше нуля (сума витрати).
  static String? positiveNumber(String? value) {
    if (value == null || value.trim().isEmpty) return 'Enter a value';
    final number = parseNumber(value);
    if (number == null) return 'Enter a valid number';
    if (number <= 0) return 'Value must be greater than zero';
    if (number > 10000000) return 'Value is too large';
    return null;
  }

  /// Число не менше нуля (бюджет).
  static String? nonNegativeNumber(String? value) {
    if (value == null || value.trim().isEmpty) return 'Enter a value';
    final number = parseNumber(value);
    if (number == null) return 'Enter a valid number';
    if (number < 0) return 'Value cannot be negative';
    if (number > 10000000) return 'Value is too large';
    return null;
  }
}
