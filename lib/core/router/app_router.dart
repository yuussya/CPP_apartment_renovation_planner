import 'package:flutter/material.dart';

import 'package:apartment_renovation_planner/core/services/app_services.dart';
import 'package:apartment_renovation_planner/features/auth/screens/forgot_password_screen.dart';
import 'package:apartment_renovation_planner/features/auth/screens/login_screen.dart';
import 'package:apartment_renovation_planner/features/auth/screens/register_screen.dart';
import 'package:apartment_renovation_planner/features/expenses/screens/expense_form_screen.dart';
import 'package:apartment_renovation_planner/features/expenses/screens/expenses_screen.dart';
import 'package:apartment_renovation_planner/features/home/screens/home_screen.dart';
import 'package:apartment_renovation_planner/features/profile/screens/profile_screen.dart';
import 'package:apartment_renovation_planner/features/projects/screens/project_details_screen.dart';
import 'package:apartment_renovation_planner/features/projects/screens/project_form_screen.dart';
import 'package:apartment_renovation_planner/features/projects/screens/projects_screen.dart';
import 'package:apartment_renovation_planner/features/rooms/screens/room_form_screen.dart';
import 'package:apartment_renovation_planner/features/rooms/screens/rooms_screen.dart';
import 'package:apartment_renovation_planner/features/tasks/screens/task_form_screen.dart';
import 'package:apartment_renovation_planner/features/tasks/screens/tasks_screen.dart';

import 'app_routes.dart';

/// Навігація на основі Navigator та іменованих маршрутів.
/// Приватні маршрути недоступні без активного сеансу Firebase Auth.
class AppRouter {
  AppRouter(this.services);

  final AppServices services;

  static const _protected = {
    AppRoutes.home,
    AppRoutes.projects,
    AppRoutes.projectDetails,
    AppRoutes.projectForm,
    AppRoutes.roomForm,
    AppRoutes.taskForm,
    AppRoutes.expenseForm,
    AppRoutes.rooms,
    AppRoutes.tasks,
    AppRoutes.spendings,
    AppRoutes.profile,
  };

  Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final name = settings.name;
    if (_protected.contains(name) && services.auth.currentUser == null) {
      return _page(
        const LoginScreen(),
        const RouteSettings(name: AppRoutes.login),
      );
    }

    switch (name) {
      case AppRoutes.register:
        return _page(const RegisterScreen(), settings);
      case AppRoutes.forgotPassword:
        return _page(const ForgotPasswordScreen(), settings);
      case AppRoutes.home:
        return _instant(const HomeScreen(), settings);
      case AppRoutes.profile:
        return _instant(const ProfileScreen(), settings);
      case AppRoutes.rooms:
        return _instant(const RoomsScreen(), settings);
      case AppRoutes.roomForm:
        return _page(RoomFormScreen(roomId: _id(settings)), settings);
      case AppRoutes.projects:
        return _instant(const ProjectsScreen(), settings);
      case AppRoutes.projectDetails:
        return _page(ProjectDetailsScreen(projectId: _id(settings)), settings);
      case AppRoutes.projectForm:
        return _page(ProjectFormScreen(projectId: _id(settings)), settings);
      case AppRoutes.tasks:
        return _instant(const TasksScreen(), settings);
      case AppRoutes.taskForm:
        return _page(TaskFormScreen(taskId: _id(settings)), settings);
      case AppRoutes.spendings:
        return _instant(const ExpensesScreen(), settings);
      case AppRoutes.expenseForm:
        return _page(ExpenseFormScreen(expenseId: _id(settings)), settings);
      case AppRoutes.login:
      default:
        return _page(const LoginScreen(), settings);
    }
  }

  /// Ідентифікатор об'єкта з аргументів маршруту (`null` — створення нового).
  static String? _id(RouteSettings settings) {
    final args = settings.arguments;
    return args is String ? args : null;
  }

  /// Стандартний перехід у стилі Material.
  static Route<void> _page(Widget page, RouteSettings settings) {
    return MaterialPageRoute<void>(builder: (_) => page, settings: settings);
  }

  /// Перехід без анімації — для перемикання розділів через бічне меню.
  static Route<void> _instant(Widget page, RouteSettings settings) {
    return PageRouteBuilder<void>(
      settings: settings,
      pageBuilder: (_, __, ___) => page,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
    );
  }
}
