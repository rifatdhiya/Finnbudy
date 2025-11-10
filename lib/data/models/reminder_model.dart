import 'package:hive/hive.dart';

part 'reminder_model.g.dart';

@HiveType(typeId: 3) // Make sure this typeId is unique
class ReminderModel extends HiveObject {
  @HiveField(0)
  late String id;

  @HiveField(1)
  late String name;

  @HiveField(2)
  late double amount;

  @HiveField(3)
  late DateTime dueDate;

  @HiveField(4)
  late bool isPaid;

  ReminderModel({
    required this.id,
    required this.name,
    required this.amount,
    required this.dueDate,
    this.isPaid = false,
  });
}
