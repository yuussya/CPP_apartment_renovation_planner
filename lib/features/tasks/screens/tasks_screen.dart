import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:apartment_renovation_planner/core/router/app_routes.dart';
import 'package:apartment_renovation_planner/core/theme/app_colors.dart';
import 'package:apartment_renovation_planner/core/utils/formatters.dart';
import 'package:apartment_renovation_planner/core/widgets/app_shell.dart';
import 'package:apartment_renovation_planner/core/widgets/filter_pill.dart';
import 'package:apartment_renovation_planner/core/widgets/page_body.dart';
import 'package:apartment_renovation_planner/core/widgets/page_header.dart';
import 'package:apartment_renovation_planner/core/widgets/primary_button.dart';
import 'package:apartment_renovation_planner/core/widgets/search_field.dart';
import 'package:apartment_renovation_planner/core/widgets/sort_menu.dart';
import 'package:apartment_renovation_planner/core/widgets/state_views.dart';
import 'package:apartment_renovation_planner/core/widgets/tap_card.dart';
import 'package:apartment_renovation_planner/data/models/renovation_task.dart';
import 'package:apartment_renovation_planner/features/tasks/widgets/task_chips.dart';
import 'package:apartment_renovation_planner/state/collection_provider.dart';
import 'package:apartment_renovation_planner/state/projects_provider.dart';
import 'package:apartment_renovation_planner/state/tasks_provider.dart';

/// Розділ «Tasks»: список завдань із Firestore, пошук, фільтр за статусом
/// і сортування. Позначка «виконано» одразу синхронізується з хмарою.
class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<TasksProvider>().load();
      context.read<ProjectsProvider>().load();
    });
  }

  Future<void> _toggleDone(RenovationTask task) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<TasksProvider>().update(
            task.copyWith(
              status: task.isDone ? TaskStatus.todo : TaskStatus.done,
            ),
          );
    } on DataException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tasks = context.watch<TasksProvider>();
    final projects = context.watch<ProjectsProvider>();
    final visible = tasks.visible;
    final now = DateTime.now();

    return AppShell(
      currentRoute: AppRoutes.tasks,
      child: PageBody(
        children: [
          PageHeader(
            title: 'Tasks',
            subtitle: 'Manage and track your renovation tasks',
            actions: [
              PrimaryButton(
                label: 'Add Task',
                leadingIcon: Icons.add_rounded,
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.taskForm),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 280,
                child: SearchField(
                  hint: 'Search tasks',
                  initialValue: tasks.query,
                  onChanged: tasks.setQuery,
                ),
              ),
              SortMenu<TaskSort>(
                value: tasks.sort,
                options: TaskSort.values,
                labelOf: (s) => s.label,
                onSelected: tasks.setSort,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterPill(
                label: 'All',
                count: tasks.countFor(null),
                selected: tasks.statusFilter == null,
                onTap: () => tasks.setStatusFilter(null),
              ),
              for (final status in TaskStatus.values)
                FilterPill(
                  label: status.label,
                  count: tasks.countFor(status),
                  selected: tasks.statusFilter == status,
                  onTap: () => tasks.setStatusFilter(status),
                ),
            ],
          ),
          const SizedBox(height: 20),
          if (tasks.isLoading)
            const LoadingView(message: 'Loading tasks…')
          else if (tasks.hasError)
            ErrorView(
              message: tasks.error ?? 'Something went wrong.',
              onRetry: () => tasks.load(force: true),
            )
          else if (visible.isEmpty)
            EmptyView(
              icon: Icons.checklist_rounded,
              title: tasks.items.isEmpty ? 'No tasks yet' : 'No tasks found',
              message: tasks.items.isEmpty
                  ? 'Add your first task to get started.'
                  : 'Try another filter or search term.',
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: visible.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final task = visible[index];
                return _TaskTile(
                  task: task,
                  projectName: projects.byId(task.projectId)?.title,
                  now: now,
                  onToggle: () => _toggleDone(task),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _TaskTile extends StatelessWidget {
  const _TaskTile({
    required this.task,
    required this.projectName,
    required this.now,
    required this.onToggle,
  });

  final RenovationTask task;
  final String? projectName;
  final DateTime now;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final today = DateTime(now.year, now.month, now.day);
    final overdue = !task.isDone && task.dueDate.isBefore(today);
    return TapCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      onTap: () => Navigator.of(context)
          .pushNamed(AppRoutes.taskForm, arguments: task.id),
      child: Row(
        children: [
          IconButton(
            tooltip: task.isDone ? 'Mark as to do' : 'Mark as done',
            onPressed: onToggle,
            icon: Icon(
              task.isDone
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: task.isDone ? AppColors.success : AppColors.textMuted,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    decoration: task.isDone ? TextDecoration.lineThrough : null,
                    color: task.isDone
                        ? AppColors.textMuted
                        : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${projectName ?? 'No project'} · ${task.isDone ? Formatters.date(task.dueDate) : Formatters.dueLabel(task.dueDate, now)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: overdue ? AppColors.danger : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          PriorityChip(priority: task.priority),
          const SizedBox(width: 8),
          TaskStatusChip(status: task.status),
        ],
      ),
    );
  }
}
