import 'package:flutter/material.dart';

import 'package:apartment_renovation_planner/data/repositories/entity_repository.dart';

enum RoomType {
  kitchen('Kitchen', Icons.kitchen_outlined),
  bathroom('Bathroom', Icons.bathtub_outlined),
  bedroom('Bedroom', Icons.bed_outlined),
  livingRoom('Living room', Icons.weekend_outlined),
  hallway('Hallway', Icons.door_front_door_outlined),
  other('Other', Icons.meeting_room_outlined);

  const RoomType(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Кімната квартири, у якій виконуються ремонтні роботи.
class Room implements Entity {
  const Room({
    required this.id,
    required this.name,
    required this.type,
    required this.areaM2,
    this.projectId,
    this.notes = '',
  });

  @override
  final String id;
  final String name;
  final RoomType type;

  /// Площа в квадратних метрах.
  final double areaM2;
  final String? projectId;
  final String notes;
}
