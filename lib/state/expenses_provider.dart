import 'package:apartment_renovation_planner/data/models/expense.dart';

import 'collection_provider.dart';

/// Стан списку витрат: фільтр за категорією та підсумки.
class ExpensesProvider extends CollectionProvider<Expense> {
  ExpensesProvider(super.repository);

  ExpenseCategory? _category;

  /// `null` — усі категорії.
  ExpenseCategory? get category => _category;

  void setCategory(ExpenseCategory? value) {
    _category = value;
    notifyListeners();
  }

  /// Витрати вибраної категорії, найновіші першими.
  List<Expense> get visible {
    final list =
        items.where((e) => _category == null || e.category == _category).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  double get total => items.fold(0, (sum, e) => sum + e.amount);

  double totalForProject(String projectId) => items
      .where((e) => e.projectId == projectId)
      .fold(0, (sum, e) => sum + e.amount);
}
