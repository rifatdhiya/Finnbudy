import '../entities/expense.dart';

abstract class TransactionRepository {
  Future<List<Expense>> getAllTransactions();
  Future<void> addTransaction(Expense transaction);
  Future<void> updateTransaction(String id, Expense transaction);
  Future<void> deleteTransaction(String id);
  // We can add more specific methods later, e.g., getTransactionsInDateRange
}
