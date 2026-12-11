import 'package:flutter_test/flutter_test.dart';

import 'package:apartment_renovation_planner/core/config/app_config.dart';

void main() {
  group('AppEnvironment', () {
    test('parses known names and falls back to dev', () {
      expect(AppEnvironment.parse('prod'), AppEnvironment.prod);
      expect(AppEnvironment.parse('dev'), AppEnvironment.dev);
      expect(AppEnvironment.parse('unknown'), AppEnvironment.dev);
    });
  });

  group('AppConfig', () {
    test('dev and prod differ in name, logging and banner', () {
      final dev = AppConfig.fromValues(
        env: 'dev',
        appName: 'Apartment Planner DEV',
        enableLogging: true,
        showEnvBanner: true,
      );
      final prod = AppConfig.fromValues(
        env: 'prod',
        appName: 'Apartment Planner',
        enableLogging: false,
        showEnvBanner: false,
      );
      expect(dev.isProd, isFalse);
      expect(prod.isProd, isTrue);
      expect(dev.appName, isNot(prod.appName));
      expect(dev.enableLogging, isTrue);
      expect(prod.showEnvBanner, isFalse);
    });

    test('without dart-define the app starts as dev', () {
      expect(AppConfig.current.environment, AppEnvironment.dev);
      expect(AppConfig.current.enableLogging, isTrue);
    });
  });
}
