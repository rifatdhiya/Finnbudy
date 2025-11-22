import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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
    final theme = Theme.of(context);
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (context) {
            final repo = Provider.of<HiveTransactionRepository>(context, listen: false);
            return DashboardViewModel(repo);
          }
        ),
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
                      final now = DateTime.now();
                      final monthlyTransactions = transactionBox.values.where((t) => 
                        t.date.year == now.year && t.date.month == now.month
                      ).toList();
                      budgetVm.calculateBudgets(categoryBox.values.toList(), monthlyTransactions);

                      return ListView(
                        padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 80.0),
                        children: [
                          _buildHeader(context, "Rifat Dhiya"),
                          const SizedBox(height: 24),
                          _buildFilter(context, dashboardVm),
                          const SizedBox(height: 16),
                          _buildPeriodNavigator(context, dashboardVm),
                          const SizedBox(height: 16),
                          _buildSummaryCards(context, dashboardVm.totalExpenses, dashboardVm.totalIncome, dashboardVm.expenseTitle, dashboardVm.incomeTitle),
                          const SizedBox(height: 32),
                          _buildRemindersSection(context),
                          const SizedBox(height: 32),
                          if (budgetVm.budgetEntries.isNotEmpty) ...[
                            _BudgetSection(budgetEntries: budgetVm.budgetEntries),
                             const SizedBox(height: 32),
                          ],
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
          backgroundColor: theme.colorScheme.primary,
          foregroundColor: theme.colorScheme.onPrimary,
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: const Icon(Icons.add),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String name) {
    final theme = Theme.of(context);
    return Row(children: [
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text("Selamat Datang,", style: theme.textTheme.titleMedium?.copyWith(color: Colors.grey[400])), 
        Text(name, style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold))
      ]),
      const Spacer(),
      IconButton(icon: const Icon(Icons.category_outlined, size: 26), onPressed: () => Navigator.pushNamed(context, '/categories')),
      IconButton(icon: const Icon(Icons.notifications_outlined, size: 28), onPressed: () => Navigator.pushNamed(context, '/reminders')),
    ]);
  }

  Widget _buildFilter(BuildContext context, DashboardViewModel viewModel) {
    final theme = Theme.of(context);
    return SegmentedButton<ReportFilter>(
      segments: const <ButtonSegment<ReportFilter>>[
        ButtonSegment(value: ReportFilter.daily, label: Text('Hari')),
        ButtonSegment(value: ReportFilter.weekly, label: Text('Minggu')),
        ButtonSegment(value: ReportFilter.monthly, label: Text('Bulan')),
      ],
      selected: <ReportFilter>{viewModel.currentFilter},
      onSelectionChanged: (Set<ReportFilter> newSelection) {
        viewModel.setFilter(newSelection.first);
      },
      style: SegmentedButton.styleFrom(
        backgroundColor: theme.colorScheme.surfaceContainerHighest,
        foregroundColor: theme.colorScheme.onSurface,
        selectedForegroundColor: theme.colorScheme.onPrimary,
        selectedBackgroundColor: theme.colorScheme.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      )
    );
  }

  Widget _buildPeriodNavigator(BuildContext context, DashboardViewModel viewModel) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: viewModel.goToPreviousPeriod,
          style: IconButton.styleFrom(backgroundColor: theme.colorScheme.surfaceContainerHighest),
        ),
        Expanded(
          child: GestureDetector(
            onTap: () async {
              // Implement date picker if needed
            },
            child: Text(
              viewModel.periodTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: viewModel.goToNextPeriod,
          style: IconButton.styleFrom(backgroundColor: theme.colorScheme.surfaceContainerHighest),
        ),
      ],
    );
  }

  Widget _buildSummaryCards(BuildContext context, double totalExpenses, double totalIncome, String expenseTitle, String incomeTitle) {
    final formatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    return Row(children: [
      Expanded(child: _SummaryCard(title: expenseTitle, amount: formatter.format(totalExpenses), icon: Icons.arrow_downward_rounded, color: Colors.redAccent)),
      const SizedBox(width: 16),
      Expanded(child: _SummaryCard(title: incomeTitle, amount: formatter.format(totalIncome), icon: Icons.arrow_upward_rounded, color: Colors.greenAccent))
    ]);
  }

  Widget _buildRemindersSection(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text("Pengingat Pembayaran", style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)), 
          TextButton(onPressed: () => Navigator.pushNamed(context, '/add_reminder'), child: const Text("Tambah"))
        ]),
        const SizedBox(height: 10),
        Consumer<ReminderRepository>(
          builder: (context, reminderRepo, _) {
            return ValueListenableBuilder(
              valueListenable: reminderRepo.getListenable(),
              builder: (context, Box<ReminderModel> box, _) {
                final upcoming = box.values.where((r) => !r.isPaid).toList()..sort((a,b) => a.dueDate.compareTo(b.dueDate));
                if (upcoming.isEmpty) {
                  return const Center(child: Padding(padding: EdgeInsets.symmetric(vertical: 48.0), child: Text("Tidak ada pengingat untuk saat ini.")));
                }
                return Column(children: upcoming.map((r) => _ReminderTile(reminder: r)).toList());
              }
            );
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
      category: 'bills',
      type: TransactionType.expense,
    );
    await transactionRepo.addTransaction(newTransaction);

    reminder.isPaid = true;
    await reminderRepo.updateReminder(reminder);

    await NotificationService().cancelNotification(reminder.id);

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('"${reminder.name}" ditandai lunas.'),
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final formatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final date = DateFormat('d MMM', 'id_ID').format(reminder.dueDate);
    final isOverdue = reminder.dueDate.isBefore(DateTime.now());

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
      decoration: BoxDecoration(
        color: isOverdue ? Colors.red.withAlpha(38) : theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(children: [
        const Icon(Icons.receipt_long_outlined, color: Colors.cyanAccent, size: 28),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(reminder.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            Text("Jatuh tempo: $date", style: TextStyle(color: isOverdue ? Colors.redAccent : Colors.grey[400], fontSize: 12)),
            Text(formatter.format(reminder.amount), style: TextStyle(color: Colors.grey[300], fontSize: 13, fontWeight: FontWeight.w500)),
          ]),
        ),
        TextButton(onPressed: () => _markAsPaid(context), child: const Text("Lunas")),
        IconButton(
          icon: const Icon(Icons.edit, size: 20), 
          onPressed: () => Navigator.pushNamed(context, '/add_reminder', arguments: reminder),
          tooltip: 'Ubah Pengingat',
        ),
      ]),
    );
  }
}

class _BudgetSection extends StatelessWidget {
  final List<BudgetEntry> budgetEntries;
  const _BudgetSection({required this.budgetEntries});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Anggaran Bulan Ini", style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        ...budgetEntries.map((entry) {
          return _BudgetEntryItem(entry: entry);
        }),
      ],
    );
  }
}

class _BudgetEntryItem extends StatelessWidget {
  final BudgetEntry entry;
  const _BudgetEntryItem({required this.entry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final formatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final Color progressColor = entry.percentage > 0.8 ? Colors.redAccent : (entry.percentage > 0.5 ? Colors.orangeAccent : Colors.greenAccent);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(IconData(entry.category.iconCodePoint, fontFamily: 'MaterialIcons'), color: Color(entry.category.colorValue), size: 20),
                  const SizedBox(width: 12),
                  Text(entry.category.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              Text(
                "${formatter.format(entry.totalSpent)} / ${formatter.format(entry.budgetAmount)}",
                style: TextStyle(color: Colors.grey[400], fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: entry.percentage,
              minHeight: 10,
              backgroundColor: theme.colorScheme.surface,
              color: progressColor,
            ),
          ),
        ],
      ),
    );
  }
}

Widget _buildRecentTransactions(BuildContext context, List<TransactionModel> transactions) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text("Transaksi di Periode Ini", style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)), 
          TextButton(onPressed: () => Navigator.pushNamed(context, '/reports'), child: const Text("Lihat Semua"))
        ]),
        const SizedBox(height: 10),
        if (transactions.isEmpty) ...[
          const Center(child: Padding(padding: EdgeInsets.symmetric(vertical: 48.0), child: Text("Tidak ada transaksi pada periode ini.")))
        ] else ...[
          _TransactionListView(transactions: transactions),
        ]
      ],
    );
  }
class _TransactionListView extends StatelessWidget {
  final List<TransactionModel> transactions;
  const _TransactionListView({required this.transactions});

  @override
  Widget build(BuildContext context) {
    return Consumer<CategoryRepository>(
      builder: (context, categoryRepo, _) {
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
    );
  }
}

class _NeumorphicIcon extends StatelessWidget {
  final IconData iconData;
  final Color color;
  final Color backgroundColor;

  const _NeumorphicIcon({required this.iconData, required this.color, required this.backgroundColor });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
        boxShadow: [
          // Bottom-right shadow
          BoxShadow(
            color: Colors.black.withAlpha(76),
            offset: const Offset(5, 5),
            blurRadius: 10,
          ),
          // Top-left highlight
          BoxShadow(
            color: Colors.white.withAlpha(13),
            offset: const Offset(-5, -5),
            blurRadius: 10,
          ),
        ],
      ),
      child: Icon(iconData, color: color, size: 22),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final TransactionModel transaction;
  final CategoryModel? category;
  const _TransactionTile({required this.transaction, this.category});

  void _showOptions(BuildContext context) {
    final repo = context.read<HiveTransactionRepository>();
    showModalBottomSheet(
      context: context, 
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (ctx) {
      return Wrap(children: <Widget>[
        ListTile(leading: const Icon(Icons.edit), title: const Text('Ubah'), onTap: () {
            Navigator.pop(context);
            Navigator.pushNamed(context, '/add', arguments: transaction);
        }),
        ListTile(leading: const Icon(Icons.delete_outline), title: const Text('Hapus'), onTap: () async {
            Navigator.pop(context);
            await repo.deleteTransaction(transaction);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text('Transaksi "${transaction.title}" dihapus.'),
                behavior: SnackBarBehavior.floating,
              ));
            }
        }),
      ]);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isIncome = transaction.type == TransactionType.income;
    final formatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final amountString = (isIncome ? '+' : '-') + formatter.format(transaction.amount);
    final catIcon = category != null ? IconData(category!.iconCodePoint, fontFamily: 'MaterialIcons') : Icons.category_rounded;
    final catColor = category != null ? Color(category!.colorValue) : Colors.grey;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        onTap: () => _showOptions(context),
        leading: _NeumorphicIcon(
          iconData: catIcon,
          color: catColor,
          backgroundColor: theme.colorScheme.surfaceContainerHighest,
        ),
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: color.withAlpha(51),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Flexible(child: Text(title, style: TextStyle(color: Colors.grey[400]), overflow: TextOverflow.ellipsis)),
          ],
        ),
        const SizedBox(height: 12),
        Text(amount, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: Colors.white))
      ]),
    );
  }
}
