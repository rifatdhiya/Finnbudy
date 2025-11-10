import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../../data/models/transaction_model.dart';
import '../../../../data/models/category_model.dart';
import '../../../../data/models/reminder_model.dart';
import '../../../../data/repositories/hive_transaction_repository.dart';
import '../../../../data/repositories/category_repository.dart';
import '../../../../data/repositories/reminder_repository.dart';
import '../../../../core/services/notification_service.dart';
import '../viewmodels/dashboard_viewmodel.dart';
import '../viewmodels/budget_viewmodel.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => DashboardViewModel(context.read<HiveTransactionRepository>())),
        ChangeNotifierProvider(create: (context) => BudgetViewModel()),
      ],
      child: Scaffold(
        body: SafeArea(
          child: Consumer2<DashboardViewModel, BudgetViewModel>(
            builder: (context, dashboardVm, budgetVm, _) {
              final transactionRepo = context.watch<HiveTransactionRepository>();
              final categoryRepo = context.watch<CategoryRepository>();
              
              return ValueListenableBuilder(
                valueListenable: transactionRepo.getListenable(),
                builder: (context, Box<TransactionModel> transactionBox, _) {
                  return ValueListenableBuilder(
                    valueListenable: categoryRepo.getListenable(),
                    builder: (context, Box<CategoryModel> categoryBox, _) {
                      budgetVm.calculateBudgets(categoryBox.values.toList(), transactionBox.values.toList());

                      return ListView(
                        padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 80.0),
                        children: [
                          _buildHeader(context, "Rifat Dhiya"),
                          const SizedBox(height: 24),
                          _buildSummaryCards(context, dashboardVm.totalExpenses, dashboardVm.totalIncome),
                          const SizedBox(height: 24),
                          _buildRemindersSection(context),
                          const SizedBox(height: 24),
                          // Budget section only shows if there are budgets set.
                          if (budgetVm.budgetEntries.isNotEmpty) ...[
                            _BudgetSection(budgetEntries: budgetVm.budgetEntries),
                             const SizedBox(height: 24),
                          ],
                          _buildWeeklyChart(context, dashboardVm),
                          const SizedBox(height: 24),
                          _buildRecentTransactions(context, dashboardVm.recentTransactions),
                        ],
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => Navigator.pushNamed(context, '/add'),
          backgroundColor: Colors.cyanAccent,
          child: const Icon(Icons.add, color: Colors.black),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String name) {
    return Row(children: [
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("Selamat Datang,", style: TextStyle(color: Colors.grey[400])), Text(name, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold))]),
      const Spacer(),
      IconButton(icon: const Icon(Icons.category_outlined, size: 26), onPressed: () => Navigator.pushNamed(context, '/categories')),
      IconButton(icon: const Icon(Icons.notifications_outlined, size: 28), onPressed: () => Navigator.pushNamed(context, '/reminders')),
    ]);
  }

  Widget _buildSummaryCards(BuildContext context, double totalExpenses, double totalIncome) {
    final formatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    return Row(children: [
      Expanded(child: _SummaryCard(title: "Pengeluaran Bulan Ini", amount: formatter.format(totalExpenses), icon: Icons.arrow_downward_rounded, color: Colors.redAccent)),
      const SizedBox(width: 16),
      Expanded(child: _SummaryCard(title: "Pemasukan Bulan Ini", amount: formatter.format(totalIncome), icon: Icons.arrow_upward_rounded, color: Colors.greenAccent))
    ]);
  }

  Widget _buildRemindersSection(BuildContext context) {
    final reminderRepo = context.watch<ReminderRepository>();
    return Column(
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text("Pengingat Pembayaran", style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)), TextButton(onPressed: () => Navigator.pushNamed(context, '/add_reminder'), child: const Text("Tambah"))]),
        const SizedBox(height: 10),
        ValueListenableBuilder(
          valueListenable: reminderRepo.getListenable(),
          builder: (context, Box<ReminderModel> box, _) {
            final upcoming = box.values.where((r) => !r.isPaid).toList()..sort((a,b) => a.dueDate.compareTo(b.dueDate));
            if (upcoming.isEmpty) {
              return const Center(child: Padding(padding: EdgeInsets.all(32.0), child: Text("Tidak ada pengingat.")));
            }
            return Column(children: upcoming.map((r) => _ReminderTile(reminder: r)).toList());
          }
        )
      ],
    );
  }
}

class _ReminderTile extends StatelessWidget {
  final ReminderModel reminder;
  const _ReminderTile({required this.reminder});

  void _markAsPaid(BuildContext context) async {
    final reminderRepo = context.read<ReminderRepository>();
    final transactionRepo = context.read<HiveTransactionRepository>();

    final newTransaction = TransactionModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: reminder.name,
      amount: reminder.amount,
      date: DateTime.now(),
      category: 'bills', // A default category, can be improved
      type: TransactionType.expense,
    );
    await transactionRepo.addTransaction(newTransaction);

    reminder.isPaid = true;
    await reminderRepo.updateReminder(reminder);

    await NotificationService().cancelNotification(reminder.id);

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('"${reminder.name}" ditandai lunas dan ditambahkan ke transaksi.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final date = DateFormat('d MMM', 'id_ID').format(reminder.dueDate);
    final isOverdue = reminder.dueDate.isBefore(DateTime.now());

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: isOverdue ? Colors.red.withOpacity(0.1) : const Color(0xFF1A2C33),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 12.0),
        child: Row(children: [
          const Icon(Icons.receipt_long_outlined, color: Colors.cyanAccent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(reminder.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              Text("Jatuh tempo: $date", style: TextStyle(color: isOverdue ? Colors.redAccent : Colors.grey[400], fontSize: 12)),
              Text(formatter.format(reminder.amount), style: TextStyle(color: Colors.grey[400], fontSize: 12)),
            ]),
          ),
          TextButton(onPressed: () => _markAsPaid(context), child: const Text("Lunas")),
          IconButton(icon: const Icon(Icons.edit, size: 20), onPressed: () => Navigator.pushNamed(context, '/add_reminder', arguments: reminder)),
        ]),
      ),
    );
  }
}


class _BudgetSection extends StatelessWidget {
  final List<BudgetEntry> budgetEntries;
  const _BudgetSection({required this.budgetEntries});

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text("Anggaran Bulan Ini", style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            // Tombol Kelola dipindahkan ke header utama
          ],
        ),
        const SizedBox(height: 16),
        ...budgetEntries.map((entry) {
          final Color progressColor = entry.percentage > 0.8 ? Colors.redAccent : (entry.percentage > 0.5 ? Colors.orangeAccent : Colors.greenAccent);
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(IconData(entry.category.iconCodePoint, fontFamily: 'MaterialIcons'), color: Color(entry.category.colorValue), size: 20),
                          const SizedBox(width: 8),
                          Text(entry.category.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                      Text(
                        "${formatter.format(entry.totalSpent)} / ${formatter.format(entry.budgetAmount)}",
                        style: TextStyle(color: Colors.grey[400], fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: entry.percentage,
                      minHeight: 10,
                      backgroundColor: const Color(0xFF1A2C33),
                      color: progressColor,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

// OTHER WIDGETS (WeeklyChart, RecentTransactions, etc.) remain largely the same

Widget _buildWeeklyChart(BuildContext context, DashboardViewModel viewModel) {
    final formatter = NumberFormat.compact(locale: 'id_ID');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Aktivitas Mingguan", style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        SizedBox(
          height: 150,
          child: BarChart(
            BarChartData(
              maxY: viewModel.maxY,
              barGroups: viewModel.weeklyChartData,
              titlesData: FlTitlesData(
                  show: true,
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (double value, TitleMeta meta) {
                        final style = TextStyle(color: Colors.grey[600], fontSize: 12);
                        final day = DateTime.now().subtract(Duration(days: 6 - value.toInt()));
                        final text = DateFormat.E('id_ID').format(day);
                        return SideTitleWidget(axisSide: meta.axisSide, child: Text(text, style: style));
                      },
                      reservedSize: 28,
                    ),
                  ),
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 40, getTitlesWidget: (value, meta) {
                     if (value == 0 || value == viewModel.maxY) return const SizedBox.shrink();
                     return Text(formatter.format(value), style: TextStyle(color: Colors.grey[600], fontSize: 10));
                  }))),
              borderData: FlBorderData(show: false),
              gridData: const FlGridData(show: false),
              barTouchData: BarTouchData(enabled: true, 
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (group) => Colors.blueGrey,
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final amount = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(rod.toY);
                    return BarTooltipItem(amount, const TextStyle(color: Colors.white));
                  }
                )
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRecentTransactions(BuildContext context, List<TransactionModel> transactions) {
    return Column(
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text("Transaksi Terbaru", style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)), TextButton(onPressed: () => Navigator.pushNamed(context, '/reports'), child: const Text("Lihat Semua"))]),
        const SizedBox(height: 10),
        if (transactions.isEmpty)
          const Center(child: Padding(padding: EdgeInsets.all(32.0), child: Text("Belum ada transaksi.")))
        else
          _TransactionListView(transactions: transactions),
      ],
    );
  }
class _TransactionListView extends StatelessWidget {
  final List<TransactionModel> transactions;
  const _TransactionListView({required this.transactions});

  @override
  Widget build(BuildContext context) {
    final categoryRepo = context.watch<CategoryRepository>();
    return ValueListenableBuilder(
        valueListenable: categoryRepo.getListenable(),
        builder: (context, Box<CategoryModel> box, _){ 
          final categoryMap = {for (var cat in box.values) cat.id: cat};
          return Column(
            children: transactions.map((t) => _TransactionTile(transaction: t, category: categoryMap[t.category])).toList(),
          );
        },
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final TransactionModel transaction;
  final CategoryModel? category;
  const _TransactionTile({required this.transaction, this.category});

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
    final isIncome = transaction.type == TransactionType.income;
    final formatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final amountString = "${isIncome ? '+' : '-'} ${formatter.format(transaction.amount)}";
    final catIcon = category != null ? IconData(category!.iconCodePoint, fontFamily: 'MaterialIcons') : Icons.category_rounded;
    final catColor = category != null ? Color(category!.colorValue) : Colors.grey;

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
}

class _SummaryCard extends StatelessWidget {
  final String title; final String amount; final IconData icon; final Color color;
  const _SummaryCard({required this.title, required this.amount, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 8),
            Flexible(child: Text(title, style: TextStyle(color: Colors.grey[400]))),
          ],
        ),
        const SizedBox(height: 12),
        Text(amount, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: Colors.white))
      ]),
    ),
  );
}
