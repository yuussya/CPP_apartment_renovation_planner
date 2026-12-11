import 'package:flutter/material.dart';

/// Прогрес окремого проєкту (рядок у блоці «Project Progress»).
class ProjectProgress {
  const ProjectProgress({
    required this.name,
    required this.progress,
    required this.icon,
    required this.color,
    required this.background,
  });

  final String name;
  final double progress;
  final IconData icon;
  final Color color;
  final Color background;

  int get percent => (progress * 100).round();
}

/// Найближче завдання (блок «Upcoming Tasks»).
class UpcomingTask {
  const UpcomingTask(this.title, this.due);

  final String title;
  final String due;
}

enum ActivityKind { completed, inProgress, expense }

/// Запис у таблиці «Recent Activity» (формується з завдань і витрат).
class ActivityItem {
  const ActivityItem({
    required this.text,
    required this.project,
    required this.date,
    required this.sortDate,
    required this.kind,
  });

  final String text;
  final String project;
  final String date;
  final DateTime sortDate;
  final ActivityKind kind;
}
