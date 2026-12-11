import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:apartment_renovation_planner/core/router/app_routes.dart';
import 'package:apartment_renovation_planner/core/services/app_services.dart';
import 'package:apartment_renovation_planner/core/theme/app_colors.dart';
import 'package:apartment_renovation_planner/core/utils/formatters.dart';
import 'package:apartment_renovation_planner/core/widgets/app_shell.dart';
import 'package:apartment_renovation_planner/core/widgets/confirm_dialog.dart';
import 'package:apartment_renovation_planner/core/widgets/danger_button.dart';
import 'package:apartment_renovation_planner/core/widgets/detail_row.dart';
import 'package:apartment_renovation_planner/core/widgets/page_body.dart';
import 'package:apartment_renovation_planner/core/widgets/page_header.dart';
import 'package:apartment_renovation_planner/core/widgets/secondary_button.dart';
import 'package:apartment_renovation_planner/core/widgets/section_card.dart';
import 'package:apartment_renovation_planner/core/widgets/state_views.dart';
import 'package:apartment_renovation_planner/core/widgets/status_chip.dart';
import 'package:apartment_renovation_planner/data/repositories/storage_repository.dart';
import 'package:apartment_renovation_planner/features/projects/widgets/project_widgets.dart';
import 'package:apartment_renovation_planner/state/editor_provider.dart';
import 'package:apartment_renovation_planner/state/expenses_provider.dart';
import 'package:apartment_renovation_planner/state/projects_provider.dart';
import 'package:apartment_renovation_planner/state/tasks_provider.dart';

/// Перегляд проєкту: обкладинка, параметри, використання бюджету, завдання.
class ProjectDetailsScreen extends StatelessWidget {
  const ProjectDetailsScreen({super.key, required this.projectId});

  final String? projectId;

  Future<void> _delete(BuildContext context) async {
    final projects = context.read<ProjectsProvider>();
    final project = projects.byId(projectId);
    if (project == null) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await confirmDelete(
      context,
      title: 'Delete project?',
      message: '“${project.title}” and its cover image will be removed.',
    );
    if (!confirmed || !context.mounted) return;

    final editor = ProjectEditorProvider(
      projects,
      context.read<StorageRepository>(),
      () => AppScope.of(context).auth.currentUser?.uid,
    );
    final ok = await editor.deleteProject(project);
    editor.dispose();
    if (ok) {
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Project deleted')));
    } else {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not delete the project')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final project = context.watch<ProjectsProvider>().byId(projectId);
    final tasks = context.watch<TasksProvider>();
    final expenses = context.watch<ExpensesProvider>();

    if (project == null) {
      return AppShell(
        currentRoute: AppRoutes.projects,
        child: PageBody(
          maxWidth: 900,
          children: [
            const PageHeader(title: 'Project', subtitle: 'Project details'),
            const SizedBox(height: 24),
            const EmptyView(
              icon: Icons.search_off_rounded,
              title: 'Project not found',
              message: 'It may have been deleted.',
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: SecondaryButton(
                label: 'Back to projects',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      );
    }

    final projectTasks = tasks.forProject(project.id);
    final spent = expenses.totalForProject(project.id);
    final ratio =
        project.budget == 0 ? 0.0 : (spent / project.budget).clamp(0.0, 1.0);
    final overBudget = spent > project.budget;

    return AppShell(
      currentRoute: AppRoutes.projects,
      child: PageBody(
        maxWidth: 900,
        children: [
          PageHeader(
            title: project.title,
            subtitle: project.status.label,
            actions: [
              SecondaryButton(
                label: 'Back',
                leading: const Icon(Icons.arrow_back_rounded, size: 18),
                onPressed: () => Navigator.of(context).pop(),
              ),
              SecondaryButton(
                label: 'Edit',
                leading: const Icon(Icons.edit_outlined, size: 18),
                onPressed: () => Navigator.of(context)
                    .pushNamed(AppRoutes.projectForm, arguments: project.id),
              ),
              DangerButton(label: 'Delete', onPressed: () => _delete(context)),
            ],
          ),
          const SizedBox(height: 24),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: ProjectCover(url: project.coverUrl, height: 220),
          ),
          const SizedBox(height: 24),
          SectionCard(
            title: 'Details',
            subtitle: 'Basic information about the project.',
            child: Column(
              children: [
                DetailRow(label: 'Status', value: project.status.label),
                DetailRow(label: 'Budget', value: Formatters.money(project.budget)),
                DetailRow(
                  label: 'Description',
                  value: project.description.isEmpty ? '—' : project.description,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SectionCard(
            title: 'Budget usage',
            subtitle: 'Expenses linked to this project.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${Formatters.money(spent)} of ${Formatters.money(project.budget)}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    StatusChip(
                      label: overBudget ? 'OVER BUDGET' : 'ON TRACK',
                      color: overBudget ? AppColors.danger : AppColors.success,
                      background: overBudget
                          ? const Color(0xFFFEF2F2)
                          : AppColors.successBg,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 8,
                    color: overBudget ? AppColors.danger : AppColors.primary,
                    backgroundColor: AppColors.track,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SectionCard(
            title: 'Tasks (${projectTasks.length})',
            subtitle: 'Work planned for this project.',
            child: projectTasks.isEmpty
                ? const Text(
                    'No tasks yet.',
                    style: TextStyle(color: AppColors.textSecondary),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: projectTasks.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 24, color: AppColors.border),
                    itemBuilder: (context, index) {
                      final task = projectTasks[index];
                      return InkWell(
                        onTap: () => Navigator.of(context)
                            .pushNamed(AppRoutes.taskForm, arguments: task.id),
                        child: Row(
                          children: [
                            Icon(
                              task.isDone
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 20,
                              color: task.isDone
                                  ? AppColors.success
                                  : AppColors.textMuted,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                task.title,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              task.status.label,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
