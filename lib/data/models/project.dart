import 'package:flutter/material.dart';

import 'package:apartment_renovation_planner/data/repositories/entity_repository.dart';

enum ProjectStatus {
  planned('Planned', Icons.edit_calendar_outlined),
  inProgress('In progress', Icons.construction_rounded),
  completed('Completed', Icons.check_circle_outline_rounded);

  const ProjectStatus(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Проєкт ремонту (кімната або етап робіт) з бюджетом і обкладинкою.
class Project implements Entity {
  const Project({
    required this.id,
    required this.title,
    required this.budget,
    this.description = '',
    this.status = ProjectStatus.planned,
    this.coverUrl,
    this.coverPath,
  });

  @override
  final String id;
  final String title;
  final String description;
  final double budget;
  final ProjectStatus status;

  /// Посилання для показу обкладинки (Firebase Storage download URL).
  final String? coverUrl;

  /// Шлях файлу в Storage (потрібен для видалення файлу).
  final String? coverPath;

  Project copyWith({
    String? title,
    String? description,
    double? budget,
    ProjectStatus? status,
    String? coverUrl,
    String? coverPath,
    bool clearCover = false,
  }) {
    return Project(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      budget: budget ?? this.budget,
      status: status ?? this.status,
      coverUrl: clearCover ? null : (coverUrl ?? this.coverUrl),
      coverPath: clearCover ? null : (coverPath ?? this.coverPath),
    );
  }
}
