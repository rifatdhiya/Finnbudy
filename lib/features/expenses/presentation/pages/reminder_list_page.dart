import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../../data/models/reminder_model.dart';
import '../../../../data/repositories/reminder_repository.dart';

class ReminderListPage extends StatelessWidget {
  const ReminderListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final reminderRepo = context.read<ReminderRepository>(); // Menggunakan read karena hanya untuk aksi

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Pengingat'),
      ),
      body: ValueListenableBuilder(
        valueListenable: context.watch<ReminderRepository>().getListenable(), // Menggunakan watch untuk rebuild
        builder: (context, Box<ReminderModel> box, _) {
          final reminders = box.values.toList()..sort((a, b) => b.dueDate.compareTo(a.dueDate));

          if (reminders.isEmpty) {
            return const Center(
              child: Text(
                'Tidak ada pengingat yang tersimpan.',
                style: TextStyle(color: Colors.grey),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: reminders.length,
            itemBuilder: (context, index) {
              final reminder = reminders[index];
              final formatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
              final date = DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(reminder.dueDate);

              return Dismissible(
                key: Key(reminder.id), // Kunci unik untuk setiap item
                direction: DismissDirection.endToStart,
                onDismissed: (direction) async {
                  await reminderRepo.deleteReminder(reminder);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('"${reminder.name}" telah dihapus.')),
                    );
                  }
                },
                background: Container(
                  color: Colors.redAccent,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                child: Opacity(
                  opacity: reminder.isPaid ? 0.5 : 1.0,
                  child: Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: Icon(
                        reminder.isPaid ? Icons.check_circle : Icons.notifications,
                        color: reminder.isPaid ? Colors.greenAccent : Colors.cyanAccent,
                      ),
                      title: Text(reminder.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Jatuh tempo: $date'),
                          Text(formatter.format(reminder.amount)),
                        ],
                      ),
                      trailing: reminder.isPaid ? const Text('LUNAS', style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)) : null,
                      onTap: () {
                        Navigator.pushNamed(context, '/add_reminder', arguments: reminder);
                      },
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
