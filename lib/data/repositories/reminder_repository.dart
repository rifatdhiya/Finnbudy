import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/reminder_model.dart';

class ReminderRepository {
  final Box<ReminderModel> _box;

  ReminderRepository(this._box);

  ValueListenable<Box<ReminderModel>> getListenable() => _box.listenable();

  Future<void> addReminder(ReminderModel reminder) async {
    await _box.put(reminder.id, reminder);
  }

  Future<void> updateReminder(ReminderModel reminder) async {
    await reminder.save();
  }

  Future<void> deleteReminder(ReminderModel reminder) async {
    await reminder.delete();
  }

  List<ReminderModel> getAllReminders() {
    return _box.values.toList();
  }
}
