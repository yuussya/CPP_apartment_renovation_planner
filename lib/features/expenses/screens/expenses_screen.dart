import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:apartment_renovation_planner/core/router/app_routes.dart';
import 'package:apartment_renovation_planner/core/theme/app_colors.dart';
import 'package:apartment_renovation_planner/core/utils/formatters.dart';
import 'package:apartment_renovation_planner/core/widgets/app_shell.dart';
import 'package:apartment_renovation_planner/core/widgets/filter_pill.dart';
import 'package:apartment_renovation_planner/core/widgets/icon_badge.dart';
import 'package:apartment_renovation_planner/core/widgets/page_body.dart';
import 'package:apartment_renovation_planner/core/widgets/page_header.dart';
import 'package:apartment_renovation_planner/core/widgets/primary_button.dart';
import 'package:apartment_renovation_planner/core/widgets/responsive_row.dart';
import 'package:apartment_renovation_planner/core/widgets/stat_card.dart';
import 'package:apartment_renovation_planner/core/widgets/state_views.dart';
import 'package:apartment_renovation_planner/core/widgets/tap_card.dart';
import 'package:apartment_renovation_planner/data/models/expense.dart';
import 'package:apartment_renovation_planner/state/expenses_provider.dart';
import 'package:apartment_renovation_planner/state/projects_provider.dart';

/// Розділ «Budget & Expenses»: підсумки та список витрат із Firestore.
class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ExpensesProvider>().load();
      context.read<ProjectsProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final expenses = context.watch<ExpensesProvider>();
    final projects = context.watch<ProjectsProvider>();
    final visible = expenses.visible;
    final loaded = !expenses.isLoading && !expenses.hasError;
    final budget = projects.totalBudget;
    final remaining = budget - expenses.total;

    return AppShell(
      currentRoute: AppRoutes.spendings,
      child: PageBody(
        children: [
          PageHeader(
            title: 'Budget & Expenses',
            subtitle: 'Monitor real-time renovation costs and materials',
            actions: [
              PrimaryButton(
                label: 'Add Expense',
                leadingIcon: Icons.add_rounded,
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.expenseForm),
              ),
            ],
          ),
          const SizedBox(height: 24),
          ResponsiveRow(
            breakpoint: 760,
            children: [
              StatCard(
                icon: Icons.payments_outlined,
                iconColor: AppColors.success,
                iconBackground: AppColors.successBg,
                label: 'Total spent',
                value: loaded ? Formatters.money(expenses.total) : '—',
              ),
              StatCard(
                icon: Icons.account_balance_wallet_outlined,
                iconColor: AppColors.info,
                iconBackground: AppColors.infoBg,
                label: 'Planned budget',
                value: Formatters.money(budget),
              ),
              StatCard(
                icon: Icons.savings_outlined,
                iconColor: remaining < 0 ? AppColors.danger : AppColors.warning,
                iconBackground: remaining < 0
                    ? const Color(0xFFFEF2F2)
                    : AppColors.warningBg,
                label: 'Remaining',
                value: loaded ? Formatters.money(remaining) : '—',
              ),
            ],
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterPill(
                label: 'All',
                selected: expenses.category == null,
                onTap: () => expenses.setCategory(null),
              ),
              for (final category in ExpenseCategory.values)
                FilterPill(
                  label: category.label,
                  selected: expenses.category == category,
                  onTap: () => expenses.setCategory(category),
                ),
            ],
          ),
          const SizedBox(height: 20),
          if (expenses.isLoading)
            const LoadingView(message: 'Loading expenses…')
          else if (expenses.hasError)
            ErrorView(
              message: expenses.error ?? 'Something went wrong.',
              onRetry: () => expenses.load(force: true),
            )
          else if (visible.isEmpty)
            EmptyView(
              icon: Icons.receipt_long_outlined,
              title: expenses.items.isEmpty
                  ? 'No expenses yet'
                  : 'No expenses in this category',
              message: expenses.items.isEmpty
                  ? 'Add your first expense to track the budget.'
                  : 'Choose another category.',
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: visible.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final expense = visible[index];
                return _ExpenseTile(
                  expense: expense,
                  projectName: projects.byId(expense.projectId)?.title,
                );
              },
            ),
        ],
      ),
    );
  }
}

class _ExpenseTile extends StatelessWidget {
  const _ExpenseTile({required this.expense, required this.projectName});

  final Expense expense;
  final String? projectName;

  @override
  Widget build(BuildContext context) {
    return TapCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      onTap: () => Navigator.of(context)
          .pushNamed(AppRoutes.expenseForm, arguments: expense.id),
      child: Row(
        children: [
          IconBadge(
            icon: expense.category.icon,
            color: AppColors.primary,
            background: AppColors.primaryLight,
            size: 40,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${expense.category.label} · ${projectName ?? 'No project'} · ${Formatters.date(expense.date)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (expense.receiptUrl != null) ...[
            const Icon(
              Icons.receipt_long_outlined,
              size: 18,
              color: AppColors.textMuted,
            ),
            const SizedBox(width: 10),
          ],
          Text(
            Formatters.money(expense.amount),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
