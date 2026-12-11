import 'package:sentry_flutter/sentry_flutter.dart';

/// Звітування про помилки через Sentry.
///
/// Firebase Crashlytics не підтримує Web (цільова платформа проєкту),
/// тому для цієї платформи використовується Sentry.
abstract final class ErrorReportingService {
  /// `false`, якщо застосунок запущено без SENTRY_DSN.
  static bool get isEnabled => Sentry.isEnabled;

  /// Генерує тестову помилку та надсилає її до Sentry.
  static Future<void> sendTestError() async {
    try {
      throw StateError('Test error: Apartment Planner lab 4');
    } catch (error, stackTrace) {
      await Sentry.captureException(error, stackTrace: stackTrace);
    }
  }
}
