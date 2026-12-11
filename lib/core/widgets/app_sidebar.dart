import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:apartment_renovation_planner/core/router/app_routes.dart';
import 'package:apartment_renovation_planner/core/theme/app_colors.dart';
import 'package:apartment_renovation_planner/core/theme/app_spacing.dart';
import 'package:apartment_renovation_planner/core/widgets/user_avatar.dart';
import 'package:apartment_renovation_planner/core/services/app_services.dart';
import 'package:apartment_renovation_planner/features/auth/data/app_user.dart';
import 'package:apartment_renovation_planner/state/expenses_provider.dart';
import 'package:apartment_renovation_planner/state/projects_provider.dart';
import 'package:apartment_renovation_planner/state/rooms_provider.dart';
import 'package:apartment_renovation_planner/state/session.dart';
import 'package:apartment_renovation_planner/state/tasks_provider.dart';

class _NavItem {
  const _NavItem(this.label, this.icon, this.route);

  final String label;
  final IconData icon;
  final String route;
}

/// Бічне меню: логотип, розділи, використання сховища, поточний користувач.
class AppSidebar extends StatelessWidget {
  const AppSidebar({
    super.key,
    required this.currentRoute,
    this.inDrawer = false,
  });

  final String currentRoute;
  final bool inDrawer;

  static const _items = [
    _NavItem('Dashboard', Icons.home_rounded, AppRoutes.home),
    _NavItem('Projects', Icons.home_work_rounded, AppRoutes.projects),
    _NavItem('Rooms', Icons.meeting_room_rounded, AppRoutes.rooms),
    _NavItem('Tasks', Icons.checklist_rounded, AppRoutes.tasks),
    _NavItem('Spendings', Icons.account_balance_wallet_rounded,
        AppRoutes.spendings),
    _NavItem('Settings', Icons.settings_rounded, AppRoutes.profile),
  ];

  void _go(BuildContext context, String route) {
    final navigator = Navigator.of(context);
    // На сторінках перегляду/редагування назва маршруту відрізняється від
    // назви розділу, тому перехід у розділ дозволено й звідти.
    final onSectionRoot = ModalRoute.of(context)?.settings.name == route;
    if (inDrawer) navigator.pop();
    if (!onSectionRoot) {
      navigator.pushNamedAndRemoveUntil(route, (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: inDrawer ? null : AppSpacing.sidebarWidth,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 28),
            child: AppLogo(),
          ),
          for (final item in _items)
            _NavTile(
              item: item,
              selected: item.route == currentRoute,
              onTap: () => _go(context, item.route),
            ),
          const Spacer(),
          const _CloudCard(),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 12),
          const _UserTile(),
        ],
      ),
    );
  }
}

/// Логотип «Renovate» (індиго-плитка з молотком + назва).
class AppLogo extends StatelessWidget {
  const AppLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.hardware_rounded, color: Colors.white, size: 16),
        ),
        const SizedBox(width: 8),
        const Text(
          'Renovate',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textSecondary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? const Color(0xFFF5F6FC) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Icon(item.icon, size: 18, color: color),
                const SizedBox(width: 12),
                Text(
                  item.label,
                  style: TextStyle(
                    color: color,
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Стан хмарної синхронізації: кількість записів, що зберігаються в Firestore.
class _CloudCard extends StatelessWidget {
  const _CloudCard();

  @override
  Widget build(BuildContext context) {
    final projects = context.watch<ProjectsProvider>().items.length;
    final rooms = context.watch<RoomsProvider>().items.length;
    final tasks = context.watch<TasksProvider>().items.length;
    final expenses = context.watch<ExpensesProvider>().items.length;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.cloud_done_outlined, size: 14, color: AppColors.primary),
              SizedBox(width: 6),
              Text(
                'CLOUD SYNC',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '$projects projects · $rooms rooms',
            style: const TextStyle(color: Color(0xFF818CF8), fontSize: 11),
          ),
          Text(
            '$tasks tasks · $expenses expenses',
            style: const TextStyle(color: Color(0xFF818CF8), fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile();

  Future<void> _signOut(BuildContext context) async {
    final services = AppScope.of(context);
    final navigator = Navigator.of(context);
    await services.auth.signOut();
    await services.analytics.logEvent('logout');
    if (context.mounted) resetUserData(context);
    navigator.pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final auth = AppScope.of(context).auth;
    return StreamBuilder<AppUser?>(
      stream: auth.userChanges,
      initialData: auth.currentUser,
      builder: (context, snapshot) {
        final user = snapshot.data;
        return Row(
          children: [
            UserAvatar(
              photoUrl: user?.photoUrl,
              name: user?.shownName ?? 'U',
              radius: 16,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user?.shownName ?? 'User',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    user?.email ?? '',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Log out',
              iconSize: 18,
              color: AppColors.textMuted,
              icon: const Icon(Icons.logout_rounded),
              onPressed: () => _signOut(context),
            ),
          ],
        );
      },
    );
  }
}
