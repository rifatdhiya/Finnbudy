import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../data/models/category_model.dart';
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
  Color _color = Colors.cyan;

  bool get _isEditing => widget.category != null;

  final List<IconData> _icons = [
    Icons.shopping_cart, Icons.fastfood, Icons.movie, Icons.local_gas_station, 
    Icons.train, Icons.health_and_safety, Icons.school, Icons.home, 
    Icons.phone_android, Icons.wifi, Icons.receipt, Icons.games, 
    Icons.subscriptions, Icons.card_giftcard, Icons.pets, Icons.flight,
    Icons.build, Icons.sports_esports, Icons.music_note, Icons.business_center,
  ];

  final List<Color> _colors = [
    Colors.redAccent, Colors.pinkAccent, Colors.purpleAccent, Colors.deepPurpleAccent,
    Colors.indigoAccent, Colors.blueAccent, Colors.lightBlueAccent, Colors.cyanAccent,
    Colors.tealAccent, Colors.greenAccent, Colors.lightGreenAccent, Colors.amberAccent,
    Colors.orangeAccent, Colors.deepOrangeAccent, Colors.brown, Colors.blueGrey,
  ];

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _nameController = TextEditingController(text: widget.category!.name);
      _iconCodePoint = widget.category!.iconCodePoint;
      _color = Color(widget.category!.colorValue);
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
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 5),
                              itemCount: _icons.length,
                              itemBuilder: (context, index) {
                                final icon = _icons[index];
                                return InkWell(
                                  onTap: () => setDialogState(() => tempIconCodePoint = icon.codePoint),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      border: Border.all(color: tempIconCodePoint == icon.codePoint ? Colors.cyanAccent : Colors.transparent, width: 2),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(icon, size: 30, color: tempIconCodePoint == icon.codePoint ? Colors.cyanAccent : Colors.white),
                                  ),
                                );
                              },
                            ),
                            GridView.builder(
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 5),
                              itemCount: _colors.length,
                              itemBuilder: (context, index) {
                                final color = _colors[index];
                                return InkWell(
                                  onTap: () => setDialogState(() => tempColor = color),
                                  child: Container(
                                    margin: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: tempColor == color ? Colors.white : Colors.transparent, width: 2),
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
                TextButton(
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
    if (_formKey.currentState!.validate()) {
      final repo = context.read<CategoryRepository>();
      final newCategory = CategoryModel(
        id: _isEditing ? widget.category!.id : DateTime.now().millisecondsSinceEpoch.toString(),
        name: _nameController.text,
        iconCodePoint: _iconCodePoint,
        colorValue: _color.value,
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
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Ubah Kategori' : 'Tambah Kategori'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Nama Kategori'),
              validator: (value) => value == null || value.isEmpty ? 'Nama tidak boleh kosong' : null,
              autovalidateMode: AutovalidateMode.onUserInteraction, // Ditambahkan untuk diagnosis
            ),
            const SizedBox(height: 20),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: _color,
                child: Icon(IconData(_iconCodePoint, fontFamily: 'MaterialIcons'), color: Colors.white),
              ),
              title: const Text('Ikon & Warna Kategori'),
              subtitle: const Text('Ketuk untuk memilih'),
              onTap: _showIconAndColorPicker,
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                textStyle: const TextStyle(fontSize: 16)
              ),
              onPressed: _submit,
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}
