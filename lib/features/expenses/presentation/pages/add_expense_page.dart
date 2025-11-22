import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../../data/models/transaction_model.dart';
import '../../../../data/models/category_model.dart';
import '../../../../data/repositories/hive_transaction_repository.dart';
import '../../../../data/repositories/category_repository.dart';
import '../../../../core/input_formatters.dart';

class AddTransactionPage extends StatefulWidget {
  final TransactionModel? transaction;

  const AddTransactionPage({super.key, this.transaction});

  @override
  State<AddTransactionPage> createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends State<AddTransactionPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late DateTime _selectedDate;
  String? _selectedCategoryId;
  late TransactionType _transactionType;

  bool get isEditing => widget.transaction != null;

  @override
  void initState() {
    super.initState();
    final formatter = NumberFormat.decimalPattern('id_ID');
    if (isEditing) {
      final t = widget.transaction!;
      _titleController = TextEditingController(text: t.title);
      _amountController = TextEditingController(text: formatter.format(t.amount));
      _selectedDate = t.date;
      _selectedCategoryId = t.category;
      _transactionType = t.type;
    } else {
      _titleController = TextEditingController();
      _amountController = TextEditingController();
      _selectedDate = DateTime.now();
      _transactionType = TransactionType.expense;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _saveTransaction() async {
    if (_formKey.currentState?.validate() ?? false) {
      if (_selectedCategoryId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Silakan pilih kategori terlebih dahulu.")),
        );
        return;
      }

      final repo = context.read<HiveTransactionRepository>();
      final amount = double.tryParse(_amountController.text.replaceAll('.', '')) ?? 0.0;

      try {
        if (isEditing) {
          final t = widget.transaction!;
          t.title = _titleController.text;
          t.amount = amount;
          t.date = _selectedDate;
          t.category = _selectedCategoryId!;
          t.type = _transactionType;
          await repo.updateTransaction(t);
        } else {
          final newTransaction = TransactionModel(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            title: _titleController.text,
            amount: amount,
            date: _selectedDate,
            category: _selectedCategoryId!,
            type: _transactionType,
          );
          await repo.addTransaction(newTransaction);
        }
        if (mounted) Navigator.pop(context);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Gagal menyimpan transaksi: $e")),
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
        title: Text(isEditing ? 'Ubah Transaksi' : 'Tambah Transaksi', style: const TextStyle(fontWeight: FontWeight.bold)), 
        centerTitle: true, 
        leading: IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            _buildTypeSelector(theme),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceVariant.withOpacity(0.5),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  _buildTextField(
                    label: "Judul", 
                    hint: "Contoh: Makan siang", 
                    controller: _titleController,
                    icon: Icons.title_rounded,
                  ),
                  const Divider(),
                  _buildAmountField(),
                ],
              ),
            ),
            const SizedBox(height: 24),
             Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceVariant.withOpacity(0.5),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Kategori", style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  _buildCategoryChips(),
                  const Divider(height: 24),
                  _buildDateField(context),
                ],
              ),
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
  
  Widget _buildTypeSelector(ThemeData theme) {
    return Center(
      child: SegmentedButton<TransactionType>(
        segments: const <ButtonSegment<TransactionType>>[
          ButtonSegment(value: TransactionType.expense, label: Text('Pengeluaran'), icon: Icon(Icons.arrow_downward)),
          ButtonSegment(value: TransactionType.income, label: Text('Pemasukan'), icon: Icon(Icons.arrow_upward)),
        ],
        selected: <TransactionType>{_transactionType},
        onSelectionChanged: (Set<TransactionType> newSelection) {
          setState(() {
            _transactionType = newSelection.first;
            _selectedCategoryId = null;
          });
        },
        style: SegmentedButton.styleFrom(
          backgroundColor: theme.colorScheme.surfaceVariant.withOpacity(0.5),
          foregroundColor: theme.colorScheme.onSurface,
          selectedForegroundColor: _transactionType == TransactionType.income ? Colors.greenAccent : Colors.redAccent,
          selectedBackgroundColor: _transactionType == TransactionType.income ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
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
        hintText: "Contoh: 25.000", 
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

  Widget _buildCategoryChips() {
    final categoryRepo = context.watch<CategoryRepository>();
    return ValueListenableBuilder(
      valueListenable: categoryRepo.getListenable(),
      builder: (context, Box<CategoryModel> box, _) {
        final categories = box.values.where((c) => c.type == _transactionType).toList();
        if (categories.isEmpty) {
          return Center(
            child: TextButton(onPressed: () => Navigator.pushNamed(context, '/categories'), child: Text('Tidak ada kategori ${_transactionType.name}. Tambah sekarang.')),
          );
        }
        return Wrap(
          spacing: 8.0,
          runSpacing: 8.0,
          children: categories.map((cat) => ChoiceChip(
            label: Text(cat.name),
            avatar: Icon(IconData(cat.iconCodePoint, fontFamily: 'MaterialIcons'), size: 18, color: _selectedCategoryId == cat.id ? Colors.black : Colors.white),
            selected: _selectedCategoryId == cat.id,
            onSelected: (selected) => setState(() => _selectedCategoryId = cat.id),
            selectedColor: Color(cat.colorValue),
            labelStyle: TextStyle(color: _selectedCategoryId == cat.id ? Colors.black : Colors.white, fontWeight: FontWeight.bold),
            backgroundColor: Theme.of(context).colorScheme.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Color(cat.colorValue))),
          )).toList(),
        );
      },
    );
  }
  
  Widget _buildDateField(BuildContext context) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(context: context, initialDate: _selectedDate, firstDate: DateTime(2000), lastDate: DateTime.now().add(const Duration(days: 365)));
        if (picked != null) setState(() => _selectedDate = picked);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          children: [
             Icon(Icons.calendar_today_outlined, color: Colors.grey[400]),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Tanggal", style: TextStyle(color: Colors.grey, fontSize: 12)),
                const SizedBox(height: 4),
                Text(DateFormat('EEEE, d MMMM y', 'id_ID').format(_selectedDate), style: const TextStyle(fontSize: 16)),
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
      onPressed: _saveTransaction, 
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
      ),
      child: Text(isEditing ? 'Simpan Perubahan' : 'Simpan Transaksi', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
    );
  }
}
