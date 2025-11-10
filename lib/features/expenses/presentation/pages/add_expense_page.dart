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
      _selectedCategoryId = t.category; // Assuming t.category is the ID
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
    if (_formKey.currentState?.validate() ?? false && _selectedCategoryId != null) {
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
    } else if (_selectedCategoryId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Silakan pilih kategori terlebih dahulu.")),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Edit Transaksi' : 'Tambah Transaksi', style: const TextStyle(fontWeight: FontWeight.bold)), centerTitle: true, leading: IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            _buildTypeSelector(),
            const SizedBox(height: 24),
            _buildSectionTitle("Kategori"),
            _buildCategoryChips(),
            const SizedBox(height: 24),
            _buildTextField(label: "Nama Transaksi", hint: "Contoh: Makan siang", controller: _titleController),
            const SizedBox(height: 16),
            _buildAmountField(),
            const SizedBox(height: 16),
             _buildSectionTitle("Tanggal Transaksi"),
            _buildDateField(context),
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
  
  Widget _buildSectionTitle(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 8.0),
    child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
  );

  Widget _buildTypeSelector() {
    // This can be enhanced to filter categories based on type if needed
    return Center(
      child: ToggleButtons(
        isSelected: [_transactionType == TransactionType.expense, _transactionType == TransactionType.income],
        onPressed: (index) => setState(() {
          _transactionType = index == 0 ? TransactionType.expense : TransactionType.income;
          _selectedCategoryId = null;
        }),
        borderRadius: BorderRadius.circular(8),
        selectedColor: Colors.black,
        fillColor: Colors.cyanAccent,
        color: Colors.cyanAccent,
        constraints: const BoxConstraints(minWidth: 120, minHeight: 40),
        children: const [Text('Pengeluaran'), Text('Pemasukan')],
      ),
    );
  }
  
  Widget _buildTextField({required String label, required String hint, required TextEditingController controller}) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(labelText: label, hintText: hint, hintStyle: TextStyle(color: Colors.grey[600])),
      validator: (v) => (v == null || v.isEmpty) ? 'Field ini tidak boleh kosong' : null,
    );
  }

  Widget _buildAmountField() {
    return TextFormField(
      controller: _amountController,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: "Nominal", hintText: "Contoh: 25000", hintStyle: TextStyle(color: Colors.grey[600])),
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
        final categories = box.values.toList();
        if (categories.isEmpty) {
          return Center(
            child: TextButton(onPressed: () => Navigator.pushNamed(context, '/categories'), child: const Text('Kategori kosong. Tambah sekarang.')),
          );
        }
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: categories.map((cat) => Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: ChoiceChip(
                label: Text(cat.name),
                avatar: Icon(IconData(cat.iconCodePoint, fontFamily: 'MaterialIcons'), size: 18, color: _selectedCategoryId == cat.id ? Colors.black : Colors.white),
                selected: _selectedCategoryId == cat.id,
                onSelected: (selected) => setState(() => _selectedCategoryId = cat.id),
                selectedColor: Color(cat.colorValue),
                labelStyle: TextStyle(color: _selectedCategoryId == cat.id ? Colors.black : Colors.white),
                backgroundColor: const Color(0xFF1A2C33),
              ),
            )).toList(),
          ),
        );
      },
    );
  }
  
  Widget _buildDateField(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: () async {
              final picked = await showDatePicker(context: context, initialDate: _selectedDate, firstDate: DateTime(2000), lastDate: DateTime.now().add(const Duration(days: 365)));
              if (picked != null) setState(() => _selectedDate = picked);
            },
            child: InputDecorator(
              decoration: const InputDecoration(border: InputBorder.none, contentPadding: EdgeInsets.zero),
              child: Text(DateFormat('EEEE, d MMMM y', 'id_ID').format(_selectedDate), style: const TextStyle(fontSize: 16)),
            ),
          ),
        ),
        TextButton(onPressed: () => setState(() => _selectedDate = DateTime.now()), child: const Text("Hari Ini")),
        TextButton(onPressed: () => setState(() => _selectedDate = DateTime.now().subtract(const Duration(days: 1))), child: const Text("Kemarin")),
      ],
    );
  }

  Widget _buildSaveButton() {
    return ElevatedButton(
      onPressed: _saveTransaction, 
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: Colors.cyanAccent,
        foregroundColor: Colors.black,
      ),
      child: Text(isEditing ? 'Simpan Perubahan' : 'Simpan Transaksi', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
    );
  }
}
