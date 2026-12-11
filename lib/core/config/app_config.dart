import 'package:flutter/foundation.dart';

/// Середовище виконання застосунку.
enum AppEnvironment {
  dev('Development'),
  prod('Production');

  const AppEnvironment(this.label);

  final String label;

  static AppEnvironment parse(String value) {
    for (final env in values) {
      if (env.name == value) return env;
    }
    return AppEnvironment.dev;
  }
}

/// Конфігурація середовища. Значення передаються під час запуску чи збирання
/// через `--dart-define-from-file=config/<env>.json`, тому для перемикання
/// між dev і prod не потрібно змінювати код.
///
/// Це не секрети: усе, що потрапляє у клієнтську збірку, може побачити
/// користувач. Приватні ключі зберігаються лише в Secrets CI/CD.
class AppConfig {
  const AppConfig({
    required this.environment,
    required this.appName,
    required this.enableLogging,
    required this.showEnvBanner,
  });

  /// Конфігурація, зчитана зі змінних компіляції (`--dart-define`).
  /// Без параметрів застосунок запускається як dev.
  static final AppConfig current = AppConfig(
    environment: AppEnvironment.parse(_envName),
    appName: _appName,
    enableLogging: _enableLogging,
    showEnvBanner: _showEnvBanner,
  );

  static const String _envName = String.fromEnvironment('APP_ENV', defaultValue: 'dev');
  static const String _appName =
      String.fromEnvironment('APP_NAME', defaultValue: 'Apartment Planner DEV');
  static const bool _enableLogging =
      bool.fromEnvironment('ENABLE_LOGGING', defaultValue: true);
  static const bool _showEnvBanner =
      bool.fromEnvironment('SHOW_ENV_BANNER', defaultValue: true);

  final AppEnvironment environment;
  final String appName;
  final bool enableLogging;
  final bool showEnvBanner;

  bool get isProd => environment == AppEnvironment.prod;

  /// Створює конфігурацію з довільних значень (для тестів).
  factory AppConfig.fromValues({
    required String env,
    required String appName,
    required bool enableLogging,
    required bool showEnvBanner,
  }) {
    return AppConfig(
      environment: AppEnvironment.parse(env),
      appName: appName,
      enableLogging: enableLogging,
      showEnvBanner: showEnvBanner,
    );
  }
}

/// Логування, яке вмикається конфігурацією (у prod нічого не виводиться).
abstract final class AppLog {
  static void d(String message) {
    if (AppConfig.current.enableLogging) {
      debugPrint('[${AppConfig.current.environment.name}] $message');
    }
  }
}
