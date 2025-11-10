import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:collection/collection.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../../data/models/category_model.dart';
import '../../../../data/models/transaction_model.dart';
import '../../../../data/repositories/category_repository.dart';
import '../../../../data/repositories/hive_transaction_repository.dart';

enum ReportPeriod { daily, weekly, monthly }

class ReportPage extends StatefulWidget {
  const ReportPage({super.key});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  ReportPeriod _selectedPeriod = ReportPeriod.weekly;

  @override
  Widget build(BuildContext context) {
    final transactionRepo = context.watch<HiveTransactionRepository>();

    return Scaffold(
      appBar: AppBar(title: const Text('Laporan', style: TextStyle(fontWeight: FontWeight.bold)), centerTitle: true),
      body: ValueListenableBuilder<Box<TransactionModel>>(
        valueListenable: transactionRepo.getListenable(),
        builder: (context, box, _) {
          final allTransactions = box.values.toList();
          final filtered = _filterTransactions(allTransactions, _selectedPeriod);

          final totalIncome = filtered.where((t) => t.type == TransactionType.income).fold<double>(0, (sum, t) => sum + t.amount);
          final totalExpense = filtered.where((t) => t.type == TransactionType.expense).fold<double>(0, (sum, t) => sum + t.amount);
          
          final grouped = groupBy(filtered, (TransactionModel t) => DateUtils.dateOnly(t.date));

          return Column(
            children: [
              _buildPeriodSelector(),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: _buildSummaryCards(context, totalExpense, totalIncome),
              ),
              Expanded(
                child: grouped.isEmpty
                  ? const Center(child: Text('Tidak ada transaksi pada periode ini.'))
                  : _buildGroupedTransactionList(grouped),
              ),
            ],
          );
        },
      ),
    );
  }

  List<TransactionModel> _filterTransactions(List<TransactionModel> transactions, ReportPeriod period) {
    final now = DateTime.now();
    switch (period) {
      case ReportPeriod.daily:
        return transactions.where((t) => DateUtils.isSameDay(t.date, now)).toList();
      case ReportPeriod.weekly:
        final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
        final endOfWeek = startOfWeek.add(const Duration(days: 6));
        return transactions.where((t) => !t.date.isBefore(DateUtils.dateOnly(startOfWeek)) && !t.date.isAfter(DateUtils.dateOnly(endOfWeek))).toList();
      case ReportPeriod.monthly:
        return transactions.where((t) => t.date.year == now.year && t.date.month == now.month).toList();
    }
  }

  Widget _buildPeriodSelector() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Center(
        child: ToggleButtons(
          isSelected: [_selectedPeriod == ReportPeriod.daily, _selectedPeriod == ReportPeriod.weekly, _selectedPeriod == ReportPeriod.monthly],
          onPressed: (index) => setState(() {
            _selectedPeriod = ReportPeriod.values[index];
          }),
          borderRadius: BorderRadius.circular(8),
          selectedColor: Colors.black,
          fillColor: Colors.cyanAccent,
          color: Colors.cyanAccent,
          constraints: const BoxConstraints(minWidth: 100, minHeight: 40),
          children: const [Text('Harian'), Text('Mingguan'), Text('Bulanan')],
        ),
      ),
    );
  }

  Widget _buildGroupedTransactionList(Map<DateTime, List<TransactionModel>> grouped) {
    final sortedKeys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    final formatter = DateFormat('EEEE, d MMMM y', 'id_ID');
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      itemCount: sortedKeys.length,
      itemBuilder: (context, index) {
        final date = sortedKeys[index];
        final transactions = grouped[date]!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 16.0, bottom: 8.0),
              child: Text(formatter.format(date), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
            ),
            ...transactions.map((t) => _TransactionTile(transaction: t)),
          ],
        );
      },
    );
  }

  Widget _buildSummaryCards(BuildContext context, double totalExpenses, double totalIncome) {
    final formatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    return Row(children: [
      Expanded(child: _SummaryCard(title: "Total Pengeluaran", amount: formatter.format(totalExpenses), icon: Icons.arrow_downward_rounded, color: Colors.redAccent)),
      const SizedBox(width: 16),
      Expanded(child: _SummaryCard(title: "Total Pemasukan", amount: formatter.format(totalIncome), icon: Icons.arrow_upward_rounded, color: Colors.greenAccent))
    ]);
  }
}

class _TransactionTile extends StatelessWidget {
  final TransactionModel transaction;
  const _TransactionTile({required this.transaction});

  void _showOptions(BuildContext context) {
    final repo = context.read<HiveTransactionRepository>();
    showModalBottomSheet(context: context, builder: (ctx) {
      return Wrap(children: <Widget>[
        ListTile(leading: const Icon(Icons.edit), title: const Text('Ubah'), onTap: () {
            Navigator.pop(context);
            Navigator.pushNamed(context, '/add', arguments: transaction);
        }),
        ListTile(leading: const Icon(Icons.delete), title: const Text('Hapus'), onTap: () async {
            Navigator.pop(context);
            await repo.deleteTransaction(transaction);
        }),
      ]);
    });
  }

  @override
  Widget build(BuildContext context) {
    final categoryRepo = context.watch<CategoryRepository>();

    return ValueListenableBuilder(
      valueListenable: categoryRepo.getListenable(),
      builder: (context, Box<CategoryModel> box, _) {
        final category = box.values.firstWhereOrNull((c) => c.id == transaction.category);
        final isIncome = transaction.type == TransactionType.income;
        final formatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
        final amountString = "${isIncome ? '+' : '-'} ${formatter.format(transaction.amount)}";
        final catIcon = category != null ? IconData(category.iconCodePoint, fontFamily: 'MaterialIcons') : Icons.category_rounded;
        final catColor = category != null ? Color(category.colorValue) : Colors.grey;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            onTap: () => _showOptions(context),
            leading: CircleAvatar(backgroundColor: catColor.withOpacity(0.2), child: Icon(catIcon, color: catColor, size: 20)),
            title: Text(transaction.title, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(category?.name ?? "Tanpa Kategori", style: TextStyle(color: Colors.grey[400])),
            trailing: Text(amountString, style: TextStyle(color: isIncome ? Colors.greenAccent : Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        );
      }
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title; final String amount; final IconData icon; final Color color;
  const _SummaryCard({required this.title, required this.amount, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Flexible(child: Text(title, style: TextStyle(color: Colors.grey[400]))),
        ]),
        const SizedBox(height: 12),
        Text(amount, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: Colors.white))
      ]),
    ),
  );
}
