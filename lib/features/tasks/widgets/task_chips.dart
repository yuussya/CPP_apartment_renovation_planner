import 'package:flutter/material.dart';

import 'package:apartment_renovation_planner/core/theme/app_colors.dart';
import 'package:apartment_renovation_planner/core/widgets/status_chip.dart';
import 'package:apartment_renovation_planner/data/models/renovation_task.dart';

/// Бейдж статусу завдання.
class TaskStatusChip extends StatelessWidget {
  const TaskStatusChip({super.key, required this.status});

  final TaskStatus status;

  @override
  Widget build(BuildContext context) {
    final (Color fg, Color bg) = switch (status) {
      TaskStatus.todo => (AppColors.textSecondary, AppColors.track),
      TaskStatus.inProgress => (AppColors.info, AppColors.infoBg),
      TaskStatus.done => (AppColors.success, AppColors.successBg),
    };
    return StatusChip(label: status.label.toUpperCase(), color: fg, background: bg);
  }
}

/// Бейдж пріоритету завдання.
class PriorityChip extends StatelessWidget {
  const PriorityChip({super.key, required this.priority});

  final TaskPriority priority;

  @override
  Widget build(BuildContext context) {
    final (Color fg, Color bg) = switch (priority) {
      TaskPriority.low => (AppColors.textSecondary, AppColors.track),
      TaskPriority.medium => (AppColors.warning, AppColors.warningBg),
      TaskPriority.high => (AppColors.danger, const Color(0xFFFEF2F2)),
    };
    return StatusChip(
      label: priority.label.toUpperCase(),
      color: fg,
      background: bg,
      showDot: true,
    );
  }
}
