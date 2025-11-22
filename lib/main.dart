import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:device_preview/device_preview.dart';
import 'presentation/app.dart';
import 'data/models/transaction_model.dart';
import 'data/models/category_model.dart';
import 'data/models/reminder_model.dart';
import 'core/services/notification_service.dart';

void _registerAdapter<T>(TypeAdapter<T> adapter) {
  if (!Hive.isAdapterRegistered(adapter.typeId)) {
    Hive.registerAdapter(adapter);
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  await NotificationService().initialize();
  await Hive.initFlutter();

  // Register Adapters safely
  _registerAdapter(TransactionTypeAdapter());
  _registerAdapter(TransactionModelAdapter());
  _registerAdapter(CategoryModelAdapter());
  _registerAdapter(ReminderModelAdapter());

  // Open Boxes
  await Hive.openBox<TransactionModel>('transactions');
  await Hive.openBox<CategoryModel>('categories');
  await Hive.openBox<ReminderModel>('reminders');

  runApp(
    DevicePreview(
      enabled: !kReleaseMode, // Ensure it is disabled in release mode
      builder: (context) => const App(),
    ),
  );
}
