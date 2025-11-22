import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:hive/hive.dart';
import '../../../../data/models/reminder_model.dart';
import '../../../../core/input_formatters.dart';
import '../../../../core/services/notification_service.dart';

class AddEditReminderPage extends StatefulWidget {
  final ReminderModel? reminder;

  const AddEditReminderPage({super.key, this.reminder});

  @override
  State<AddEditReminderPage> createState() => _AddEditReminderPageState();
}

class _AddEditReminderPageState extends State<AddEditReminderPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _amountController;
  late DateTime _dueDate;

  bool get isEditing => widget.reminder != null;

  @override
  void initState() {
    super.initState();
    final formatter = NumberFormat.decimalPattern('id_ID');
    if (isEditing) {
      final r = widget.reminder!;
      _nameController = TextEditingController(text: r.name);
      _amountController = TextEditingController(text: formatter.format(r.amount));
      _dueDate = r.dueDate;
    } else {
      _nameController = TextEditingController();
      _amountController = TextEditingController();
      _dueDate = DateTime.now().add(const Duration(days: 1));
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _saveReminder() async {
    if (_formKey.currentState?.validate() ?? false) {
      final remindersBox = Hive.box<ReminderModel>('reminders');
      final amount = double.tryParse(_amountController.text.replaceAll('.', '')) ?? 0.0;

      try {
        ReminderModel savedReminder;
        if (isEditing) {
          final r = widget.reminder!;
          r.name = _nameController.text;
          r.amount = amount;
          r.dueDate = _dueDate;
          await r.save();
          savedReminder = r;
          if (!kIsWeb) {
            await NotificationService().cancelNotification(r.id);
          }
        } else {
          final newReminder = ReminderModel(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            name: _nameController.text,
            amount: amount,
            dueDate: _dueDate,
          );
          await remindersBox.put(newReminder.id, newReminder);
          savedReminder = newReminder;
        }

        if (!kIsWeb) {
          await NotificationService().scheduleNotification(savedReminder);
        }

        if (mounted) Navigator.pop(context);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Gagal menyimpan pengingat: $e")),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Ubah Pengingat' : 'Tambah Pengingat', style: const TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceVariant.withOpacity(0.5),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  _buildTextField(
                    label: "Nama Tagihan", 
                    hint: "Contoh: Listrik Bulanan", 
                    controller: _nameController,
                    icon: Icons.title_rounded,
                  ),
                  const Divider(),
                  _buildAmountField(),
                ],
              ),
            ),
            const SizedBox(height: 24),
             Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceVariant.withOpacity(0.5),
                borderRadius: BorderRadius.circular(16),
              ),
              child: _buildDateField(context),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16.0),
        child: _buildSaveButton(),
      ),
    );
  }

  Widget _buildTextField({required String label, required String hint, required TextEditingController controller, required IconData icon}) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label, 
        hintText: hint, 
        hintStyle: TextStyle(color: Colors.grey[600]),
        prefixIcon: Icon(icon, color: Colors.grey[400]),
        border: InputBorder.none,
      ),
      validator: (v) => (v == null || v.isEmpty) ? 'Field ini tidak boleh kosong' : null,
    );
  }

  Widget _buildAmountField() {
    return TextFormField(
      controller: _amountController,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: "Nominal", 
        hintText: "Contoh: 150.000", 
        hintStyle: TextStyle(color: Colors.grey[600]),
        prefixIcon: Icon(Icons.monetization_on_outlined, color: Colors.grey[400]),
        border: InputBorder.none,
      ),
      inputFormatters: <TextInputFormatter>[
        FilteringTextInputFormatter.digitsOnly,
        ThousandsSeparatorInputFormatter(),
      ],
      validator: (v) => (v == null || v.isEmpty) ? 'Field ini tidak boleh kosong' : null,
    );
  }

  Widget _buildDateField(BuildContext context) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(context: context, initialDate: _dueDate, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365 * 5)));
        if (picked != null) setState(() => _dueDate = picked);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0),
        child: Row(
          children: [
            Icon(Icons.calendar_today_outlined, color: Colors.grey[400]),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Tanggal Jatuh Tempo", style: TextStyle(color: Colors.grey, fontSize: 12)),
                const SizedBox(height: 4),
                Text(DateFormat('EEEE, d MMMM y', 'id_ID').format(_dueDate), style: const TextStyle(fontSize: 16)),
              ],
            ),
            const Spacer(),
            const Icon(Icons.arrow_drop_down, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    final theme = Theme.of(context);
    return ElevatedButton(
      onPressed: _saveReminder,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
      ),
      child: Text(isEditing ? 'Simpan Perubahan' : 'Simpan Pengingat', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
    );
  }
}
