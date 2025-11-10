import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/category_model.dart';

class CategoryRepository {
  final Box<CategoryModel> _categoryBox;

  CategoryRepository(this._categoryBox);

  Future<void> addCategory(CategoryModel category) async {
    await _categoryBox.add(category);
  }

  Future<void> deleteCategory(CategoryModel category) async {
    await category.delete();
  }

  Future<void> updateCategory(CategoryModel category) async {
    await category.save();
  }

  ValueListenable<Box<CategoryModel>> getListenable() {
    return _categoryBox.listenable();
  }

  List<CategoryModel> getAllCategories() {
    return _categoryBox.values.toList();
  }
}
