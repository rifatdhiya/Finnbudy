import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../../data/models/category_model.dart';
import '../../../../data/models/transaction_model.dart';
import '../../../../data/repositories/category_repository.dart';
import 'add_edit_category_page.dart';

class CategoryListPage extends StatelessWidget {
  const CategoryListPage({super.key});

  void _showOptions(BuildContext context, CategoryModel category) {
    showModalBottomSheet(      context: context, 
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (ctx) {
      return Wrap(children: <Widget>[
        ListTile(leading: const Icon(Icons.edit), title: const Text('Ubah'), onTap: () {
            Navigator.pop(context);
            Navigator.push(context, MaterialPageRoute(builder: (_) => AddEditCategoryPage(category: category)));
        }),
        ListTile(leading: const Icon(Icons.delete_outline), title: const Text('Hapus'), onTap: () {
            Navigator.pop(context);
            _showDeleteConfirmation(context, category);
        }),
      ]);
    });
  }

  void _showDeleteConfirmation(BuildContext context, CategoryModel category) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Kategori'),
        content: Text('Anda yakin ingin menghapus kategori "${category.name}"? Tindakan ini tidak bisa dibatalkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Batal')),
          TextButton(
            onPressed: () {
              context.read<CategoryRepository>().deleteCategory(category);
              Navigator.of(ctx).pop();
            },
            child: const Text('Hapus', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final repo = context.watch<CategoryRepository>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Kategori', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ValueListenableBuilder(
        valueListenable: repo.getListenable(),
        builder: (context, Box<CategoryModel> box, _) {
          final categories = box.values.toList();
          if (categories.isEmpty) {
            return const Center(child: Text('Belum ada kategori. Tekan + untuk menambah.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final category = categories[index];
              final catColor = Color(category.colorValue);
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceVariant.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ListTile(
                  onTap: () => _showOptions(context, category),
                  leading: _NeumorphicIcon( // Menggunakan widget Neumorphic
                    iconData: IconData(category.iconCodePoint, fontFamily: 'MaterialIcons'),
                    color: catColor,
                    backgroundColor: theme.colorScheme.surfaceVariant.withOpacity(0.5),
                  ),
                  title: Text(category.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(category.type == TransactionType.income ? 'Pemasukan' : 'Pengeluaran', style: TextStyle(color: Colors.grey[400])),
                  trailing: const Icon(Icons.more_vert, color: Colors.grey),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AddEditCategoryPage()),
        ),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.add),
      ),
    );
  }
}

// Widget Neumorphic yang sama dari dashboard_page.dart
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
            color: Colors.black.withOpacity(0.3),
            offset: const Offset(5, 5),
            blurRadius: 10,
          ),
          BoxShadow(
            color: Colors.white.withOpacity(0.05),
            offset: const Offset(-5, -5),
            blurRadius: 10,
          ),
        ],
      ),
      child: Icon(iconData, color: color, size: 22),
    );
  }
}
