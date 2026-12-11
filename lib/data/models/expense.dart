import 'package:flutter/material.dart';

import 'package:apartment_renovation_planner/data/repositories/entity_repository.dart';

enum ExpenseCategory {
  materials('Materials', Icons.inventory_2_outlined),
  labor('Labor', Icons.engineering_outlined),
  furniture('Furniture', Icons.chair_outlined),
  other('Other', Icons.more_horiz_rounded);

  const ExpenseCategory(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Витрата на ремонт, пов'язана з проєктом.
class Expense implements Entity {
  const Expense({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.date,
    this.projectId,
    this.notes = '',
    this.receiptUrl,
    this.receiptPath,
  });

  @override
  final String id;
  final String title;
  final ExpenseCategory category;
  final double amount;
  final DateTime date;
  final String? projectId;
  final String notes;

  /// Посилання для показу фото чека (Firebase Storage download URL).
  final String? receiptUrl;

  /// Шлях файлу чека в Storage (потрібен для видалення).
  final String? receiptPath;

  Expense copyWith({
    String? receiptUrl,
    String? receiptPath,
    bool clearReceipt = false,
  }) {
    return Expense(
      id: id,
      title: title,
      category: category,
      amount: amount,
      date: date,
      projectId: projectId,
      notes: notes,
      receiptUrl: clearReceipt ? null : (receiptUrl ?? this.receiptUrl),
      receiptPath: clearReceipt ? null : (receiptPath ?? this.receiptPath),
    );
  }
}
