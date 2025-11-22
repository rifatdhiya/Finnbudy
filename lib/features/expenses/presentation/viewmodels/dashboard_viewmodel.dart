import 'package:flutter/foundation.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../../data/models/transaction_model.dart';
import '../../../../data/repositories/hive_transaction_repository.dart';

enum ReportFilter { daily, weekly, monthly }

class DashboardViewModel extends ChangeNotifier {
  final HiveTransactionRepository _repo;

  ReportFilter _currentFilter = ReportFilter.monthly;
  ReportFilter get currentFilter => _currentFilter;

  DateTime _currentDate = DateTime.now();
  DateTime get currentDate => _currentDate;

  double _totalExpenses = 0.0;
  double get totalExpenses => _totalExpenses;

  double _totalIncome = 0.0;
  double get totalIncome => _totalIncome;

  List<TransactionModel> _recentTransactions = [];
  List<TransactionModel> get recentTransactions => _recentTransactions;

  String get expenseTitle => "Total Pengeluaran";
  String get incomeTitle => "Total Pemasukan";

  String get periodTitle {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final current = DateTime(_currentDate.year, _currentDate.month, _currentDate.day);

    switch (_currentFilter) {
      case ReportFilter.daily:
        if (current == today) return "Hari Ini";
        return DateFormat('EEEE, d MMM y', 'id_ID').format(_currentDate);
      case ReportFilter.weekly: 
        final weekDay = _currentDate.weekday;
        final startOfWeek = _currentDate.subtract(Duration(days: weekDay - 1));
        final endOfWeek = startOfWeek.add(const Duration(days: 6));
        if (DateFormat.yMd().format(startOfWeek) == DateFormat.yMd().format(today.subtract(Duration(days: today.weekday - 1)))) {
          return "Minggu Ini";
        }
        return '${DateFormat('d MMM', 'id_ID').format(startOfWeek)} - ${DateFormat('d MMM y', 'id_ID').format(endOfWeek)}';
      case ReportFilter.monthly:
        if (_currentDate.year == now.year && _currentDate.month == now.month) return "Bulan Ini";
        return DateFormat('MMMM y', 'id_ID').format(_currentDate);
    }
  }

  DashboardViewModel(this._repo) {
    _repo.getListenable().addListener(_onDataChanged);
    _onDataChanged(); // Initial data load
  }

  void setFilter(ReportFilter filter) {
    if (_currentFilter != filter) {
      _currentFilter = filter;
      _currentDate = DateTime.now(); // Reset to today when filter changes
      _onDataChanged();
    }
  }

  void goToNextPeriod(){
    switch (_currentFilter) {
      case ReportFilter.daily:
        _currentDate = _currentDate.add(const Duration(days: 1));
        break;
      case ReportFilter.weekly:
        _currentDate = _currentDate.add(const Duration(days: 7));
        break;
      case ReportFilter.monthly:
        _currentDate = DateTime(_currentDate.year, _currentDate.month + 1, _currentDate.day);
        break;
    }
    _onDataChanged();
  }

  void goToPreviousPeriod(){
     switch (_currentFilter) {
      case ReportFilter.daily:
        _currentDate = _currentDate.subtract(const Duration(days: 1));
        break;
      case ReportFilter.weekly:
        _currentDate = _currentDate.subtract(const Duration(days: 7));
        break;
      case ReportFilter.monthly:
        _currentDate = DateTime(_currentDate.year, _currentDate.month - 1, _currentDate.day);
        break;
    }
    _onDataChanged();
  }

  void _onDataChanged() {
    final allTransactions = _repo.getListenable().value.values.toList();
    List<TransactionModel> filteredTransactions;

    switch (_currentFilter) {
      case ReportFilter.daily:
        filteredTransactions = allTransactions
            .where((t) => DateFormat.yMd().format(t.date) == DateFormat.yMd().format(_currentDate))
            .toList();
        break;
      case ReportFilter.weekly:
        final weekDay = _currentDate.weekday;
        final startOfWeek = DateTime(_currentDate.year, _currentDate.month, _currentDate.day).subtract(Duration(days: weekDay - 1));
        final endOfWeek = startOfWeek.add(const Duration(days: 7));
        filteredTransactions = allTransactions
            .where((t) => !t.date.isBefore(startOfWeek) && t.date.isBefore(endOfWeek))
            .toList();
        break;
      case ReportFilter.monthly:
        filteredTransactions = allTransactions
            .where((t) => t.date.year == _currentDate.year && t.date.month == _currentDate.month)
            .toList();
        break;
    }

    _totalExpenses = filteredTransactions
        .where((t) => t.type == TransactionType.expense)
        .fold(0.0, (sum, item) => sum + item.amount);

    _totalIncome = filteredTransactions
        .where((t) => t.type == TransactionType.income)
        .fold(0.0, (sum, item) => sum + item.amount);

    filteredTransactions.sort((a, b) => b.date.compareTo(a.date));
    _recentTransactions = filteredTransactions.take(5).toList();

    notifyListeners();
  }

  @override
  void dispose() {
    _repo.getListenable().removeListener(_onDataChanged);
    super.dispose();
  }
}
