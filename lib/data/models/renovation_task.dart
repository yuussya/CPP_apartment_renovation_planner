import 'package:apartment_renovation_planner/data/repositories/entity_repository.dart';

enum TaskStatus {
  todo('To do'),
  inProgress('In progress'),
  done('Done');

  const TaskStatus(this.label);

  final String label;
}

enum TaskPriority {
  low('Low'),
  medium('Medium'),
  high('High');

  const TaskPriority(this.label);

  final String label;
}

/// Завдання ремонту, пов'язане з проєктом.
class RenovationTask implements Entity {
  const RenovationTask({
    required this.id,
    required this.title,
    required this.status,
    required this.priority,
    required this.dueDate,
    this.projectId,
    this.roomId,
    this.notes = '',
  });

  @override
  final String id;
  final String title;
  final TaskStatus status;
  final TaskPriority priority;
  final DateTime dueDate;
  final String? projectId;
  final String? roomId;
  final String notes;

  bool get isDone => status == TaskStatus.done;

  RenovationTask copyWith({TaskStatus? status}) {
    return RenovationTask(
      id: id,
      title: title,
      status: status ?? this.status,
      priority: priority,
      dueDate: dueDate,
      projectId: projectId,
      roomId: roomId,
      notes: notes,
    );
  }
}
