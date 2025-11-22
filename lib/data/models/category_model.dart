import 'package:hive/hive.dart';
import 'transaction_model.dart'; // Impor TransactionType

part 'category_model.g.dart';

@HiveType(typeId: 4)
class CategoryModel extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  int iconCodePoint;

  @HiveField(3)
  int colorValue;

  @HiveField(4)
  double? budget;

  @HiveField(5) // Tambahkan field baru
  TransactionType type;

  CategoryModel({
    required this.id,
    required this.name,
    required this.iconCodePoint,
    required this.colorValue,
    this.budget,
    this.type = TransactionType.expense, // Default ke pengeluaran
  });
}
