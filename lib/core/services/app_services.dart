import 'package:flutter/widgets.dart';

import 'package:apartment_renovation_planner/core/services/analytics_service.dart';
import 'package:apartment_renovation_planner/features/auth/data/auth_repository.dart';

/// Контейнер сервісів застосунку.
class AppServices {
  AppServices({required this.auth, required this.analytics});

  final AuthRepository auth;
  final AnalyticsService analytics;
}

/// Надає [AppServices] усьому дереву віджетів.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.services, required super.child});

  final AppServices services;

  /// Сервіси незмінні протягом життя застосунку, тому підписка
  /// на зміни не потрібна (`getInheritedWidgetOfExactType`).
  static AppServices of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in widget tree');
    return scope!.services;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => services != oldWidget.services;
}
