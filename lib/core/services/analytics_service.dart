import 'package:firebase_analytics/firebase_analytics.dart';

/// Обгортка над Firebase Analytics. Помилки аналітики ніколи не
/// переривають роботу застосунку.
class AnalyticsService {
  AnalyticsService({FirebaseAnalytics? analytics})
      : _analytics = analytics ?? FirebaseAnalytics.instance,
        observer = FirebaseAnalyticsObserver(
          analytics: analytics ?? FirebaseAnalytics.instance,
        );

  final FirebaseAnalytics _analytics;

  /// Автоматично реєструє події `screen_view` при навігації за іменованими
  /// маршрутами. Підключається до `MaterialApp.navigatorObservers`.
  final FirebaseAnalyticsObserver observer;

  Future<void> logLogin(String method) =>
      _safe(() => _analytics.logLogin(loginMethod: method));

  Future<void> logSignUp(String method) =>
      _safe(() => _analytics.logSignUp(signUpMethod: method));

  /// Власна подія з необов'язковими параметрами (рядки або числа).
  Future<void> logEvent(String name, [Map<String, Object>? parameters]) =>
      _safe(() => _analytics.logEvent(name: name, parameters: parameters));

  Future<void> _safe(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      // Аналітика не повинна впливати на користувацький сценарій.
    }
  }
}
