import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../../data/models/category_model.dart';
import '../../../../data/repositories/category_repository.dart';
import 'add_edit_category_page.dart';

class CategoryListPage extends StatelessWidget {
  const CategoryListPage({super.key});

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
    final repo = context.watch<CategoryRepository>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Kategori'),
      ),
      body: ValueListenableBuilder(
        valueListenable: repo.getListenable(),
        builder: (context, Box<CategoryModel> box, _) {
          final categories = box.values.toList();
          if (categories.isEmpty) {
            return const Center(child: Text('Belum ada kategori. Tekan + untuk menambah.'));
          }
          return ListView.builder(
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final category = categories[index];
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: Color(category.colorValue),
                  child: Icon(IconData(category.iconCodePoint, fontFamily: 'MaterialIcons'), color: Colors.white),
                ),
                title: Text(category.name),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => AddEditCategoryPage(category: category)),
                ),
                onLongPress: () => _showDeleteConfirmation(context, category),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AddEditCategoryPage()),
        ),
        child: const Icon(Icons.add),
      ),
    );
  }
}
