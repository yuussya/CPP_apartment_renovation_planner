import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:apartment_renovation_planner/core/config/app_config.dart';
import 'package:apartment_renovation_planner/core/router/app_router.dart';
import 'package:apartment_renovation_planner/core/services/app_services.dart';
import 'package:apartment_renovation_planner/core/theme/app_theme.dart';
import 'package:apartment_renovation_planner/data/repositories/firestore_codecs.dart';
import 'package:apartment_renovation_planner/data/repositories/firestore_repository.dart';
import 'package:apartment_renovation_planner/data/repositories/storage_repository.dart';
import 'package:apartment_renovation_planner/state/demo_seed_provider.dart';
import 'package:apartment_renovation_planner/state/expenses_provider.dart';
import 'package:apartment_renovation_planner/state/projects_provider.dart';
import 'package:apartment_renovation_planner/state/rooms_provider.dart';
import 'package:apartment_renovation_planner/state/tasks_provider.dart';

class RenovationApp extends StatelessWidget {
  const RenovationApp({
    super.key,
    required this.services,
    required this.initialRoute,
  });

  final AppServices services;
  final String initialRoute;

  @override
  Widget build(BuildContext context) {
    // Репозиторії Firestore читають uid поточного користувача під час кожного
    // запиту, тому один екземпляр працює для будь-якого облікового запису.
    String? uid() => services.auth.currentUser?.uid;

    // Стан піднято над MaterialApp (Lifting State Up): він доступний на всіх
    // екранах і не втрачається при навігації.
    return MultiProvider(
      providers: [
        Provider<StorageRepository>(create: (_) => FirebaseStorageRepository()),
        ChangeNotifierProvider(
          create: (_) => ProjectsProvider(
            FirestoreRepository(
              collectionName: 'projects',
              codec: const ProjectCodec(),
              uidProvider: uid,
            ),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => RoomsProvider(
            FirestoreRepository(
              collectionName: 'rooms',
              codec: const RoomCodec(),
              uidProvider: uid,
            ),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => TasksProvider(
            FirestoreRepository(
              collectionName: 'tasks',
              codec: const TaskCodec(),
              uidProvider: uid,
            ),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => ExpensesProvider(
            FirestoreRepository(
              collectionName: 'expenses',
              codec: const ExpenseCodec(),
              uidProvider: uid,
            ),
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => DemoSeedProvider(
            projects: context.read<ProjectsProvider>(),
            rooms: context.read<RoomsProvider>(),
            tasks: context.read<TasksProvider>(),
            expenses: context.read<ExpensesProvider>(),
          ),
        ),
      ],
      child: AppScope(
        services: services,
        child: MaterialApp(
          title: AppConfig.current.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          builder: (context, child) {
            final content = child ?? const SizedBox.shrink();
            if (!AppConfig.current.showEnvBanner) return content;
            // У dev-збірці у куті екрана видно позначку середовища.
            return Banner(
              message: AppConfig.current.environment.name.toUpperCase(),
              location: BannerLocation.topEnd,
              child: content,
            );
          },
          initialRoute: initialRoute,
          onGenerateRoute: AppRouter(services).onGenerateRoute,
          navigatorObservers: [services.analytics.observer],
        ),
      ),
    );
  }
}
