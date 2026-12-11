import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:apartment_renovation_planner/core/router/app_routes.dart';
import 'package:apartment_renovation_planner/core/services/app_services.dart';
import 'package:apartment_renovation_planner/core/theme/app_colors.dart';
import 'package:apartment_renovation_planner/core/utils/formatters.dart';
import 'package:apartment_renovation_planner/core/widgets/app_card.dart';
import 'package:apartment_renovation_planner/core/widgets/app_shell.dart';
import 'package:apartment_renovation_planner/core/widgets/app_text_link.dart';
import 'package:apartment_renovation_planner/core/widgets/info_chip.dart';
import 'package:apartment_renovation_planner/core/widgets/page_body.dart';
import 'package:apartment_renovation_planner/core/widgets/page_header.dart';
import 'package:apartment_renovation_planner/core/widgets/icon_badge.dart';
import 'package:apartment_renovation_planner/core/widgets/primary_button.dart';
import 'package:apartment_renovation_planner/core/widgets/responsive_row.dart';
import 'package:apartment_renovation_planner/core/widgets/stat_card.dart';
import 'package:apartment_renovation_planner/core/widgets/status_chip.dart';
import 'package:apartment_renovation_planner/data/dashboard_models.dart';
import 'package:apartment_renovation_planner/data/models/expense.dart';
import 'package:apartment_renovation_planner/data/models/project.dart';
import 'package:apartment_renovation_planner/data/models/renovation_task.dart';
import 'package:apartment_renovation_planner/core/widgets/status_banner.dart';
import 'package:apartment_renovation_planner/state/demo_seed_provider.dart';
import 'package:apartment_renovation_planner/state/expenses_provider.dart';
import 'package:apartment_renovation_planner/state/projects_provider.dart';
import 'package:apartment_renovation_planner/state/rooms_provider.dart';
import 'package:apartment_renovation_planner/state/tasks_provider.dart';

/// Головний екран / дашборд (ФВ-3): зведена статистика, прогрес проєктів,
/// найближчі завдання та остання активність. Усі дані - з Cloud Firestore (в реальному часі).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Дані для зведених показників завантажуються з Cloud Firestore.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProjectsProvider>().load();
      context.read<RoomsProvider>().load();
      context.read<TasksProvider>().load();
      context.read<ExpensesProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = AppScope.of(context).auth.currentUser;
    final projects = context.watch<ProjectsProvider>();
    final tasks = context.watch<TasksProvider>();
    final expenses = context.watch<ExpensesProvider>();
    final rooms = context.watch<RoomsProvider>();
    final seed = context.watch<DemoSeedProvider>();
    final allLoaded = !projects.isLoading &&
        !rooms.isLoading &&
        !tasks.isLoading &&
        !expenses.isLoading &&
        !projects.hasError &&
        !rooms.hasError &&
        !tasks.hasError &&
        !expenses.hasError;
    final budget = projects.totalBudget;
    final activeProjects = projects.items
        .where((p) => p.status == ProjectStatus.inProgress)
        .length;
    return AppShell(
      currentRoute: AppRoutes.home,
      child: PageBody(
        children: [
          PageHeader(
            title: 'Overview',
            subtitle:
                'Welcome back, ${user?.shownName ?? 'User'}! Track your home renovation progress',
            actions: [
              InfoChip(
                icon: Icons.calendar_today_outlined,
                label: Formatters.monthYear(DateTime.now()),
              ),
              PrimaryButton(
                label: 'Add Project',
                leadingIcon: Icons.add_rounded,
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.projectForm),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (allLoaded && seed.isEmpty) ...[
            _DemoDataCard(seed: seed),
            const SizedBox(height: 24),
          ],
          ResponsiveRow(
            breakpoint: 760,
            children: [
              StatCard(
                icon: Icons.handyman_outlined,
                iconColor: AppColors.info,
                iconBackground: AppColors.infoBg,
                label: 'Active Projects',
                value: projects.isLoading || projects.hasError
                    ? '—'
                    : '$activeProjects',
                badge: StatusChip(
                  label: 'OF ${projects.items.length}',
                  color: AppColors.success,
                  background: AppColors.successBg,
                ),
              ),
              StatCard(
                icon: Icons.hourglass_bottom_rounded,
                iconColor: AppColors.warning,
                iconBackground: AppColors.warningBg,
                label: 'Tasks in Progress',
                value: tasks.isLoading || tasks.hasError
                    ? '—'
                    : '${tasks.inProgressCount}',
                badge: StatusChip(
                  label: '${tasks.countFor(null)} TOTAL',
                  color: AppColors.warning,
                  background: AppColors.warningBg,
                ),
              ),
              StatCard(
                icon: Icons.account_balance_wallet_outlined,
                iconColor: AppColors.success,
                iconBackground: AppColors.successBg,
                label: 'Spent so far',
                value: expenses.isLoading || expenses.hasError
                    ? '—'
                    : Formatters.money(expenses.total),
                badge: Text(
                  budget > 0
                      ? '${(expenses.total / budget * 100).round()}% OF BUDGET'
                      : 'BUDGET',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          ResponsiveRow(
            breakpoint: 760,
            flexes: const [3, 2],
            spacing: 24,
            children: [
              _ProjectProgressCard(
                onViewAll: () =>
                    Navigator.of(context).pushNamed(AppRoutes.projects),
                loading: projects.isLoading,
                items: _progressItems(projects.items, tasks.items),
              ),
              _UpcomingTasksCard(
                tasks: tasks.upcoming(),
                loading: tasks.isLoading,
              ),
            ],
          ),
          const SizedBox(height: 32),
          const Text(
            'Recent Activity',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          _RecentActivityTable(
            items: _activityItems(
              tasks.items,
              expenses.items,
              projects,
            ),
          ),
        ],
      ),
    );
  }

  /// Прогрес проєкту = частка виконаних завдань серед усіх його завдань.
  static List<ProjectProgress> _progressItems(
    List<Project> projects,
    List<RenovationTask> tasks,
  ) {
    const palette = [
      (AppColors.primary, AppColors.primaryLight),
      (AppColors.success, AppColors.successBg),
      (AppColors.warning, AppColors.warningBg),
    ];
    final result = <ProjectProgress>[];
    final sorted = [...projects]
      ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    for (final project in sorted.take(4)) {
      final own = tasks.where((t) => t.projectId == project.id).toList();
      final done = own.where((t) => t.isDone).length;
      final colors = palette[result.length % palette.length];
      result.add(
        ProjectProgress(
          name: project.title,
          progress: own.isEmpty ? 0 : done / own.length,
          icon: project.status.icon,
          color: colors.$1,
          background: colors.$2,
        ),
      );
    }
    return result;
  }

  /// Остання активність: виконані й поточні завдання та витрати.
  static List<ActivityItem> _activityItems(
    List<RenovationTask> tasks,
    List<Expense> expenses,
    ProjectsProvider projects,
  ) {
    final now = DateTime.now();
    final result = <ActivityItem>[
      for (final t in tasks)
        if (t.status != TaskStatus.todo)
          ActivityItem(
            text: t.isDone
                ? "Task completed: '${t.title}'"
                : "Task in progress: '${t.title}'",
            project: projects.byId(t.projectId)?.title ?? 'No project',
            date: Formatters.dueLabel(t.dueDate, now),
            sortDate: t.dueDate,
            kind: t.isDone ? ActivityKind.completed : ActivityKind.inProgress,
          ),
      for (final e in expenses)
        ActivityItem(
          text: "Expense: '${e.title}' (${Formatters.money(e.amount)})",
          project: projects.byId(e.projectId)?.title ?? 'No project',
          date: Formatters.date(e.date),
          sortDate: e.date,
          kind: ActivityKind.expense,
        ),
    ];
    result.sort((a, b) => b.sortDate.compareTo(a.sortDate));
    return result.take(6).toList();
  }
}

/// Підказка для порожнього акаунта: завантажити демонстраційні дані.
class _DemoDataCard extends StatelessWidget {
  const _DemoDataCard({required this.seed});

  final DemoSeedProvider seed;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IconBadge(
                icon: Icons.auto_awesome_outlined,
                color: AppColors.primary,
                background: AppColors.primaryLight,
                size: 44,
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your workspace is empty',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Load demo projects, rooms, tasks and expenses to explore the app.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              PrimaryButton(
                label: seed.isBusy ? 'Loading…' : 'Load demo data',
                isLoading: seed.isBusy,
                onPressed: seed.load,
              ),
            ],
          ),
          if (seed.error != null) ...[
            const SizedBox(height: 12),
            StatusBanner(message: seed.error!),
          ],
        ],
      ),
    );
  }
}

class _ProjectProgressCard extends StatelessWidget {
  const _ProjectProgressCard({
    required this.onViewAll,
    required this.items,
    required this.loading,
  });

  final VoidCallback onViewAll;
  final List<ProjectProgress> items;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Project Progress',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              AppTextLink(label: 'View all', onTap: onViewAll),
            ],
          ),
          const SizedBox(height: 24),
          if (loading)
            const Center(child: CircularProgressIndicator(strokeWidth: 3))
          else if (items.isEmpty)
            const Text(
              'No projects yet. Add your first project.',
              style: TextStyle(color: AppColors.textSecondary),
            )
          else
            for (final project in items) ...[
              _ProgressRow(project: project),
              const SizedBox(height: 24),
            ],
        ],
      ),
    );
  }
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({required this.project});

  final ProjectProgress project;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            IconBadge(
              icon: project.icon,
              color: project.color,
              background: project.background,
              size: 36,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                project.name,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              '${project.percent}%',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: project.progress,
            minHeight: 8,
            color: project.color,
            backgroundColor: AppColors.track,
          ),
        ),
      ],
    );
  }
}

class _UpcomingTasksCard extends StatelessWidget {
  const _UpcomingTasksCard({required this.tasks, required this.loading});

  final List<RenovationTask> tasks;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final items = [
      for (final t in tasks)
        UpcomingTask(t.title, Formatters.dueLabel(t.dueDate, now)),
    ];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Upcoming Tasks',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: AppColors.track,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.more_horiz_rounded,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (loading)
            const Center(child: CircularProgressIndicator(strokeWidth: 3))
          else if (items.isEmpty)
            const Text(
              'No upcoming tasks.',
              style: TextStyle(color: AppColors.textSecondary),
            )
          else
            for (var i = 0; i < items.length; i++)
              _TimelineItem(
                task: items[i],
                isFirst: i == 0,
                isLast: i == items.length - 1,
              ),
        ],
      ),
    );
  }
}

class _TimelineItem extends StatelessWidget {
  const _TimelineItem({
    required this.task,
    required this.isFirst,
    required this.isLast,
  });

  final UpcomingTask task;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 12,
            child: Column(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(top: 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color:
                          isFirst ? AppColors.primary : const Color(0xFFD1D5DB),
                      width: 2,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(width: 1.5, color: AppColors.border),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    task.due,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentActivityTable extends StatelessWidget {
  const _RecentActivityTable({required this.items});

  final List<ActivityItem> items;

  static const _headerStyle = TextStyle(
    color: AppColors.textMuted,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.8,
  );

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 640;
          return Column(
            children: [
              if (!compact) ...[
                const Padding(
                  padding: EdgeInsets.fromLTRB(24, 20, 24, 12),
                  child: Row(
                    children: [
                      Expanded(
                          flex: 4,
                          child: Text('ACTIVITY', style: _headerStyle)),
                      Expanded(
                          flex: 3, child: Text('PROJECT', style: _headerStyle)),
                      Expanded(
                          flex: 2, child: Text('DATE', style: _headerStyle)),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'STATUS',
                          textAlign: TextAlign.right,
                          style: _headerStyle,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.border),
              ],
              if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No activity yet. Complete a task or add an expense.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: AppColors.border),
                _ActivityRow(item: items[i], compact: compact),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.item, required this.compact});

  final ActivityItem item;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (Color fg, Color bg, String label, IconData icon) =
        switch (item.kind) {
      ActivityKind.completed => (
          AppColors.success,
          AppColors.successBg,
          'COMPLETED',
          Icons.check_rounded,
        ),
      ActivityKind.inProgress => (
          AppColors.info,
          AppColors.infoBg,
          'IN PROGRESS',
          Icons.construction_rounded,
        ),
      ActivityKind.expense => (
          AppColors.warning,
          AppColors.warningBg,
          'EXPENSE',
          Icons.payments_outlined,
        ),
    };
    final avatar = CircleAvatar(
      radius: 14,
      backgroundColor: bg,
      child: Icon(icon, size: 14, color: fg),
    );
    final chip = StatusChip(label: label, color: fg, background: bg);
    const textStyle = TextStyle(fontSize: 13, fontWeight: FontWeight.w500);
    const mutedStyle = TextStyle(color: AppColors.textSecondary, fontSize: 13);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: compact
          ? Row(
              children: [
                avatar,
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.text, style: textStyle),
                      const SizedBox(height: 2),
                      Text('${item.project} • ${item.date}', style: mutedStyle),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                chip,
              ],
            )
          : Row(
              children: [
                Expanded(
                  flex: 4,
                  child: Row(
                    children: [
                      avatar,
                      const SizedBox(width: 12),
                      Expanded(child: Text(item.text, style: textStyle)),
                    ],
                  ),
                ),
                Expanded(flex: 3, child: Text(item.project, style: mutedStyle)),
                Expanded(flex: 2, child: Text(item.date, style: mutedStyle)),
                Expanded(
                  flex: 2,
                  child: Align(alignment: Alignment.centerRight, child: chip),
                ),
              ],
            ),
    );
  }
}
