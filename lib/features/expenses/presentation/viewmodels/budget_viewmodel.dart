import 'package:flutter/foundation.dart';
import '../../../../data/models/category_model.dart';
import '../../../../data/models/transaction_model.dart';

class BudgetEntry {
  final CategoryModel category;
  final double totalSpent;
  final double budgetAmount;
  double get percentage => (totalSpent / budgetAmount).clamp(0.0, 1.0);

  BudgetEntry({required this.category, required this.totalSpent, required this.budgetAmount});
}

class BudgetViewModel extends ChangeNotifier {
  List<BudgetEntry> _budgetEntries = [];
  List<BudgetEntry> get budgetEntries => _budgetEntries;

  void calculateBudgets(List<CategoryModel> allCategories, List<TransactionModel> allTransactions) {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 0);

    final budgetedCategories = allCategories.where((c) => c.budget != null && c.budget! > 0).toList();
    
    final expensesThisMonth = allTransactions.where((t) => 
        t.type == TransactionType.expense &&
        !t.date.isBefore(startOfMonth) &&
        !t.date.isAfter(endOfMonth)
    ).toList();

    List<BudgetEntry> entries = [];
    for (var category in budgetedCategories) {
      final spentInCategory = expensesThisMonth
          .where((t) => t.category == category.id)
          .fold(0.0, (sum, item) => sum + item.amount);
      
      entries.add(BudgetEntry(
        category: category,
        totalSpent: spentInCategory,
        budgetAmount: category.budget!,
      ));
    }

    _budgetEntries = entries;
    notifyListeners();
  }
}
