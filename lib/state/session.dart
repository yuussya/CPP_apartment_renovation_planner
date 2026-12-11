import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import 'expenses_provider.dart';
import 'projects_provider.dart';
import 'rooms_provider.dart';
import 'tasks_provider.dart';

/// Очищує кешовані дані користувача (викликається при виході з акаунта).
void resetUserData(BuildContext context) {
  context.read<ProjectsProvider>().reset();
  context.read<RoomsProvider>().reset();
  context.read<TasksProvider>().reset();
  context.read<ExpensesProvider>().reset();
}
