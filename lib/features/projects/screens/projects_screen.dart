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
import 'package:apartment_renovation_planner/core/widgets/state_views.dart';
import 'package:apartment_renovation_planner/core/widgets/tap_card.dart';
import 'package:apartment_renovation_planner/data/models/project.dart';
import 'package:apartment_renovation_planner/features/projects/widgets/project_widgets.dart';
import 'package:apartment_renovation_planner/state/projects_provider.dart';
import 'package:apartment_renovation_planner/state/tasks_provider.dart';

/// Розділ «Projects»: сітка проєктів, завантажених із Cloud Firestore.
class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  @override
  void initState() {
    super.initState();
    // Завантаження після першого кадру (повторні виклики ігноруються).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProjectsProvider>().load();
      context.read<TasksProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final projects = context.watch<ProjectsProvider>();
    final tasks = context.watch<TasksProvider>();
    final visible = projects.visible;

    return AppShell(
      currentRoute: AppRoutes.projects,
      child: PageBody(
        children: [
          PageHeader(
            title: 'Projects',
            subtitle: 'All your renovation projects in one place',
            actions: [
              PrimaryButton(
                label: 'Add Project',
                leadingIcon: Icons.add_rounded,
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.projectForm),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: 280,
            child: Align(
              alignment: Alignment.centerLeft,
              child: SearchField(
                hint: 'Search projects',
                initialValue: projects.query,
                onChanged: projects.setQuery,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterPill(
                label: 'All',
                count: projects.countFor(null),
                selected: projects.statusFilter == null,
                onTap: () => projects.setStatusFilter(null),
              ),
              for (final status in ProjectStatus.values)
                FilterPill(
                  label: status.label,
                  count: projects.countFor(status),
                  selected: projects.statusFilter == status,
                  onTap: () => projects.setStatusFilter(status),
                ),
            ],
          ),
          const SizedBox(height: 20),
          if (projects.isLoading)
            const LoadingView(message: 'Loading projects…')
          else if (projects.hasError)
            ErrorView(
              message: projects.error ?? 'Something went wrong.',
              onRetry: () => projects.load(force: true),
            )
          else if (visible.isEmpty)
            EmptyView(
              icon: Icons.home_work_outlined,
              title: projects.items.isEmpty ? 'No projects yet' : 'No projects found',
              message: projects.items.isEmpty
                  ? 'Create your first renovation project.'
                  : 'Try another filter or search term.',
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 360,
                mainAxisExtent: 270,
                crossAxisSpacing: 20,
                mainAxisSpacing: 20,
              ),
              itemCount: visible.length,
              itemBuilder: (context, index) {
                final project = visible[index];
                final projectTasks = tasks.forProject(project.id);
                return _ProjectCard(
                  project: project,
                  totalTasks: projectTasks.length,
                  doneTasks: projectTasks.where((t) => t.isDone).length,
                );
              },
            ),
        ],
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({
    required this.project,
    required this.totalTasks,
    required this.doneTasks,
  });

  final Project project;
  final int totalTasks;
  final int doneTasks;

  @override
  Widget build(BuildContext context) {
    final progress = totalTasks == 0 ? 0.0 : doneTasks / totalTasks;
    return TapCard(
      padding: EdgeInsets.zero,
      onTap: () => Navigator.of(context)
          .pushNamed(AppRoutes.projectDetails, arguments: project.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: ProjectCover(url: project.coverUrl, height: 110),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        project.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ProjectStatusChip(status: project.status),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Budget: ${Formatters.money(project.budget)}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Tasks: $doneTasks / $totalTasks done',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    color: AppColors.primary,
                    backgroundColor: AppColors.track,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
