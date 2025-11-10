import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/transaction_model.dart';

class HiveTransactionRepository {
  final Box<TransactionModel> _transactionBox;

  HiveTransactionRepository(this._transactionBox);

  Future<void> addTransaction(TransactionModel transaction) async {
    await _transactionBox.add(transaction);
  }

  Future<void> deleteTransaction(TransactionModel transaction) async {
    await transaction.delete();
  }

  Future<void> updateTransaction(TransactionModel transaction) async {
    await transaction.save();
  }

  // This is the key for real-time UI updates
  ValueListenable<Box<TransactionModel>> getListenable() {
    return _transactionBox.listenable();
  }
}
