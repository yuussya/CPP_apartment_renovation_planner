import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'package:apartment_renovation_planner/app.dart';
import 'package:apartment_renovation_planner/core/config/app_config.dart';
import 'package:apartment_renovation_planner/core/router/app_routes.dart';
import 'package:apartment_renovation_planner/core/services/analytics_service.dart';
import 'package:apartment_renovation_planner/core/services/app_services.dart';
import 'package:apartment_renovation_planner/features/auth/data/auth_repository.dart';
import 'package:apartment_renovation_planner/firebase_options.dart';
import 'package:apartment_renovation_planner/setup_error_app.dart';

/// Середовище задається файлом конфігурації:
/// flutter run -d chrome --dart-define-from-file=config/dev.json
/// DSN проєкту Sentry передається окремо:
/// --dart-define=SENTRY_DSN=https://...
/// Без DSN звітування про помилки вимкнене.
const String _sentryDsn = String.fromEnvironment('SENTRY_DSN');

Future<void> main() async {
  await SentryFlutter.init(
    (options) {
      options.dsn = _sentryDsn;
      options.environment = AppConfig.current.environment.name;
      options.sendDefaultPii = false;
    },
    appRunner: _bootstrap,
  );
}

Future<void> _bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppLog.d(
      'Starting ${AppConfig.current.appName} (${AppConfig.current.environment.label})');

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await FirebaseStorage.instance.useStorageEmulator('127.0.0.1', 9199);
  } catch (error) {
    runApp(SetupErrorApp(error: error));
    return;
  }

  final services = AppServices(
    auth: AuthRepository(),
    analytics: AnalyticsService(),
  );

  // Відновлення сеансу: якщо користувач уже входив, одразу відкриваємо дашборд.
  final user = await services.auth.restoreSession();

  runApp(
    RenovationApp(
      services: services,
      initialRoute: user == null ? AppRoutes.login : AppRoutes.home,
    ),
  );
}
