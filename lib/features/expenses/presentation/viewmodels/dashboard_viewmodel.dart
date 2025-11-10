import 'package:flutter/foundation.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../../data/models/transaction_model.dart';
import '../../../../data/repositories/hive_transaction_repository.dart';

class DashboardViewModel extends ChangeNotifier {
  final HiveTransactionRepository _repo;

  double _totalExpenses = 0.0;
  double get totalExpenses => _totalExpenses;

  double _totalIncome = 0.0;
  double get totalIncome => _totalIncome;

  List<TransactionModel> _recentTransactions = [];
  List<TransactionModel> get recentTransactions => _recentTransactions;

  List<BarChartGroupData> _weeklyChartData = [];
  List<BarChartGroupData> get weeklyChartData => _weeklyChartData;

  double _maxY = 0.0;
  double get maxY => _maxY;

  DashboardViewModel(this._repo) {
    _repo.getListenable().addListener(_onDataChanged);
    _onDataChanged(); // Initial data load
  }

  void _onDataChanged() {
    final allTransactions = _repo.getListenable().value.values.toList();
    allTransactions.sort((a, b) => b.date.compareTo(a.date));

    _totalExpenses = allTransactions
        .where((t) => t.type == TransactionType.expense)
        .fold(0.0, (sum, item) => sum + item.amount);

    _totalIncome = allTransactions
        .where((t) => t.type == TransactionType.income)
        .fold(0.0, (sum, item) => sum + item.amount);

    _recentTransactions = allTransactions.take(5).toList();

    _prepareWeeklyChartData(allTransactions);

    notifyListeners();
  }

  void _prepareWeeklyChartData(List<TransactionModel> transactions) {
    final today = DateTime.now();
    final last7Days = List.generate(7, (index) => today.subtract(Duration(days: index)));

    List<BarChartGroupData> data = [];
    double tempMaxY = 0;

    for (var i = 0; i < last7Days.length; i++) {
      final day = last7Days[i];
      final expensesOnDay = transactions.where((t) =>
          t.type == TransactionType.expense &&
          t.date.year == day.year &&
          t.date.month == day.month &&
          t.date.day == day.day);

      final totalOnDay = expensesOnDay.fold(0.0, (sum, item) => sum + item.amount);

      if (totalOnDay > tempMaxY) {
        tempMaxY = totalOnDay;
      }

      data.add(
        BarChartGroupData(
          x: 6 - i, // To show from left to right: oldest to newest
          barRods: [BarChartRodData(toY: totalOnDay, width: 16)],
        ),
      );
    }

    _maxY = tempMaxY * 1.2; // Add some padding to the top
    _weeklyChartData = data.reversed.toList();
  }

  @override
  void dispose() {
    _repo.getListenable().removeListener(_onDataChanged);
    super.dispose();
  }
}
