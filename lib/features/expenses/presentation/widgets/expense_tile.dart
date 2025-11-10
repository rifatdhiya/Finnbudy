import 'package:flutter/material.dart';
import '../../../../domain/entities/expense.dart';

class ExpenseTile extends StatelessWidget {
  final Expense expense;
  const ExpenseTile({super.key, required this.expense});

  String _formatAmount(double a) => 'Rp ${a.toStringAsFixed(0)}';

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 0),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(
            context,
          ).colorScheme.primary.withAlpha(30),
          child: Icon(
            Icons.receipt_long,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        title: Text(
          expense.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text('${expense.date.toLocal()}'.split(' ')[0]),
        trailing: Text(
          _formatAmount(expense.amount),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
