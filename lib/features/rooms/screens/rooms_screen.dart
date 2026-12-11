import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:apartment_renovation_planner/core/router/app_routes.dart';
import 'package:apartment_renovation_planner/core/theme/app_colors.dart';
import 'package:apartment_renovation_planner/core/widgets/app_shell.dart';
import 'package:apartment_renovation_planner/core/widgets/filter_pill.dart';
import 'package:apartment_renovation_planner/core/widgets/icon_badge.dart';
import 'package:apartment_renovation_planner/core/widgets/page_body.dart';
import 'package:apartment_renovation_planner/core/widgets/page_header.dart';
import 'package:apartment_renovation_planner/core/widgets/primary_button.dart';
import 'package:apartment_renovation_planner/core/widgets/search_field.dart';
import 'package:apartment_renovation_planner/core/widgets/state_views.dart';
import 'package:apartment_renovation_planner/core/widgets/tap_card.dart';
import 'package:apartment_renovation_planner/data/models/room.dart';
import 'package:apartment_renovation_planner/state/projects_provider.dart';
import 'package:apartment_renovation_planner/state/rooms_provider.dart';
import 'package:apartment_renovation_planner/state/tasks_provider.dart';

/// Розділ «Rooms»: кімнати квартири з Cloud Firestore (оновлюються
/// в реальному часі), із площею, проєктом і прогресом завдань.
class RoomsScreen extends StatefulWidget {
  const RoomsScreen({super.key});

  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<RoomsProvider>().load();
      context.read<ProjectsProvider>().load();
      context.read<TasksProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final rooms = context.watch<RoomsProvider>();
    final projects = context.watch<ProjectsProvider>();
    final tasks = context.watch<TasksProvider>();
    final visible = rooms.visible;

    return AppShell(
      currentRoute: AppRoutes.rooms,
      child: PageBody(
        children: [
          PageHeader(
            title: 'Rooms',
            subtitle: 'Manage project details room by room',
            actions: [
              PrimaryButton(
                label: 'Add Room',
                leadingIcon: Icons.add_rounded,
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.roomForm),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: 280,
            child: Align(
              alignment: Alignment.centerLeft,
              child: SearchField(
                hint: 'Search rooms',
                initialValue: rooms.query,
                onChanged: rooms.setQuery,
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
                count: rooms.countFor(null),
                selected: rooms.typeFilter == null,
                onTap: () => rooms.setTypeFilter(null),
              ),
              for (final type in RoomType.values)
                FilterPill(
                  label: type.label,
                  count: rooms.countFor(type),
                  selected: rooms.typeFilter == type,
                  onTap: () => rooms.setTypeFilter(type),
                ),
            ],
          ),
          const SizedBox(height: 20),
          if (rooms.isLoading)
            const LoadingView(message: 'Loading rooms…')
          else if (rooms.hasError)
            ErrorView(
              message: rooms.error ?? 'Something went wrong.',
              onRetry: () => rooms.load(force: true),
            )
          else if (visible.isEmpty)
            EmptyView(
              icon: Icons.meeting_room_outlined,
              title: rooms.items.isEmpty ? 'No rooms yet' : 'No rooms found',
              message: rooms.items.isEmpty
                  ? 'Add the rooms you are going to renovate.'
                  : 'Try another filter or search term.',
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 360,
                mainAxisExtent: 190,
                crossAxisSpacing: 20,
                mainAxisSpacing: 20,
              ),
              itemCount: visible.length,
              itemBuilder: (context, index) {
                final room = visible[index];
                final own =
                    tasks.items.where((t) => t.roomId == room.id).toList();
                return _RoomCard(
                  room: room,
                  projectName: projects.byId(room.projectId)?.title,
                  totalTasks: own.length,
                  doneTasks: own.where((t) => t.isDone).length,
                );
              },
            ),
        ],
      ),
    );
  }
}

class _RoomCard extends StatelessWidget {
  const _RoomCard({
    required this.room,
    required this.projectName,
    required this.totalTasks,
    required this.doneTasks,
  });

  final Room room;
  final String? projectName;
  final int totalTasks;
  final int doneTasks;

  @override
  Widget build(BuildContext context) {
    final progress = totalTasks == 0 ? 0.0 : doneTasks / totalTasks;
    return TapCard(
      onTap: () =>
          Navigator.of(context).pushNamed(AppRoutes.roomForm, arguments: room.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(
                icon: room.type.icon,
                color: AppColors.primary,
                background: AppColors.primaryLight,
                size: 40,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      room.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${room.type.label} · ${room.areaM2.toStringAsFixed(1)} m²',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Project: ${projectName ?? 'Not assigned'}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          const Spacer(),
          Text(
            'Tasks: $doneTasks / $totalTasks done',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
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
    );
  }
}
