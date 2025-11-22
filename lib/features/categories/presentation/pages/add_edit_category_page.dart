import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../data/models/category_model.dart';
import '../../../../data/models/transaction_model.dart';
import '../../../../data/repositories/category_repository.dart';

class AddEditCategoryPage extends StatefulWidget {
  final CategoryModel? category;

  const AddEditCategoryPage({super.key, this.category});

  @override
  State<AddEditCategoryPage> createState() => _AddEditCategoryPageState();
}

class _AddEditCategoryPageState extends State<AddEditCategoryPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  int _iconCodePoint = Icons.category.codePoint;
  Color _color = Colors.cyanAccent;
  TransactionType _type = TransactionType.expense;

  bool get _isEditing => widget.category != null;

  final List<IconData> _icons = [
    // Pengeluaran Umum
    Icons.shopping_cart_outlined,
    Icons.fastfood_outlined,
    Icons.local_gas_station_outlined,
    Icons.phone_android_outlined,
    Icons.receipt_long_outlined,
    Icons.wifi,
    Icons.health_and_safety_outlined,
    Icons.school_outlined,
    Icons.home_outlined,
    Icons.train_outlined,
    Icons.flight_takeoff,
    Icons.build_outlined,
    
    // Hiburan & Hobi
    Icons.movie_outlined,
    Icons.sports_esports_outlined,
    Icons.music_note_outlined,
    Icons.subscriptions_outlined,
    Icons.card_giftcard_outlined,
    Icons.pets_outlined,
    Icons.celebration_outlined,
    Icons.sports_soccer_outlined,
    Icons.fitness_center,
    Icons.book_outlined,

    // Pemasukan
    Icons.work_outline,
    Icons.business_center_outlined,
    Icons.attach_money,
    Icons.star_border,
    Icons.trending_up,
    Icons.account_balance_wallet_outlined,
  ];

  final List<Color> _colors = [
    // Reds & Pinks
    Colors.red.shade400, Colors.pink.shade300, Colors.purple.shade400, Colors.deepPurple.shade400, 
    // Blues
    Colors.indigo.shade400, Colors.blue.shade400, Colors.lightBlue.shade400, Colors.cyan.shade400, 
    // Greens
    Colors.teal.shade400, Colors.green.shade400, Colors.lightGreen.shade400, Colors.lime.shade600,
    // Yellows & Oranges
    Colors.amber.shade600, Colors.orange.shade600, Colors.deepOrange.shade400, 
    // Neutrals
    Colors.brown.shade400, Colors.grey.shade500, Colors.blueGrey.shade400, 
  ];

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      final c = widget.category!;
      _nameController = TextEditingController(text: c.name);
      _iconCodePoint = c.iconCodePoint;
      _color = Color(c.colorValue);
      _type = c.type;
    } else {
      _nameController = TextEditingController();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _showIconAndColorPicker() {
    int tempIconCodePoint = _iconCodePoint;
    Color tempColor = _color;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Pilih Ikon & Warna'),
              content: DefaultTabController(
                length: 2,
                child: SizedBox(
                  width: double.maxFinite,
                  height: 300,
                  child: Column(
                    children: [
                      const TabBar(
                        tabs: [Tab(text: 'Ikon'), Tab(text: 'Warna')],
                      ),
                      Expanded(
                        child: TabBarView(
                          children: [
                            GridView.builder(
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 5, mainAxisSpacing: 8, crossAxisSpacing: 8),
                              itemCount: _icons.length,
                              itemBuilder: (context, index) {
                                final icon = _icons[index];
                                final isSelected = tempIconCodePoint == icon.codePoint;
                                return GestureDetector(
                                  onTap: () => setDialogState(() => tempIconCodePoint = icon.codePoint),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: isSelected ? tempColor.withAlpha(51) : Colors.transparent,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: isSelected ? tempColor : Colors.grey.shade700, width: 1.5),
                                    ),
                                    child: Icon(icon, size: 30, color: isSelected ? tempColor : Colors.white),
                                  ),
                                );
                              },
                            ),
                            GridView.builder(
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 6, mainAxisSpacing: 8, crossAxisSpacing: 8),
                              itemCount: _colors.length,
                              itemBuilder: (context, index) {
                                final color = _colors[index];
                                final isSelected = tempColor.value == color.value;
                                return GestureDetector(
                                  onTap: () => setDialogState(() => tempColor = color),
                                  child: Container(
                                    margin: const EdgeInsets.all(2),
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: isSelected ? Colors.white : Colors.transparent, width: 3),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Batal')),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _iconCodePoint = tempIconCodePoint;
                      _color = tempColor;
                    });
                    Navigator.of(context).pop();
                  },
                  child: const Text('Pilih'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _submit() async {
    if (_formKey.currentState?.validate() ?? false) {
      final repo = context.read<CategoryRepository>();
      final newCategory = CategoryModel(
        id: _isEditing ? widget.category!.id : DateTime.now().millisecondsSinceEpoch.toString(),
        name: _nameController.text,
        iconCodePoint: _iconCodePoint,
        colorValue: _color.value,
        type: _type,
      );

      if (_isEditing) {
        await repo.updateCategory(newCategory);
      } else {
        await repo.addCategory(newCategory);
      }

      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Ubah Kategori' : 'Tambah Kategori', style: const TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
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
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: "Nama Kategori", 
                      hintText: "Contoh: Makanan",
                      prefixIcon: Icon(Icons.title_rounded, color: Colors.grey[400]),
                      border: InputBorder.none,
                    ),
                    validator: (v) => v == null || v.isEmpty ? 'Nama tidak boleh kosong' : null,
                  ),
                  const Divider(),
                  InkWell(
                    onTap: _showIconAndColorPicker,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12.0),
                      child: Row(
                        children: [
                          _NeumorphicIcon(
                            iconData: IconData(_iconCodePoint, fontFamily: 'MaterialIcons'), 
                            color: _color,
                            backgroundColor: theme.colorScheme.surfaceContainerHighest,
                           ),
                          const SizedBox(width: 16),
                          const Text("Ikon & Warna Kategori"),
                          const Spacer(),
                          const Icon(Icons.arrow_drop_down, color: Colors.grey),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            backgroundColor: theme.colorScheme.primary,
            foregroundColor: theme.colorScheme.onPrimary,
          ),
          child: Text(_isEditing ? 'Simpan Perubahan' : 'Simpan Kategori', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        ),
      ),
    );
  }

  Widget _buildTypeSelector(ThemeData theme) {
    return FormField<TransactionType>(
      builder: (FormFieldState<TransactionType> state) {
        return Center(
          child: SegmentedButton<TransactionType>(
            segments: const <ButtonSegment<TransactionType>>[
              ButtonSegment(value: TransactionType.expense, label: Text('Pengeluaran'), icon: Icon(Icons.arrow_downward)),
              ButtonSegment(value: TransactionType.income, label: Text('Pemasukan'), icon: Icon(Icons.arrow_upward)),
            ],
            selected: <TransactionType>{_type},
            onSelectionChanged: (Set<TransactionType> newSelection) {
              setState(() {
                _type = newSelection.first;
                state.didChange(newSelection.first);
              });
            },
            style: SegmentedButton.styleFrom(
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              foregroundColor: theme.colorScheme.onSurface,
              selectedForegroundColor: _type == TransactionType.income ? Colors.greenAccent : Colors.redAccent,
              selectedBackgroundColor: _type == TransactionType.income ? Colors.green.withAlpha(25) : Colors.red.withAlpha(25),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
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
          BoxShadow(
            color: Colors.black.withAlpha(76),
            offset: const Offset(5, 5),
            blurRadius: 10,
          ),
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
