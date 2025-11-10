import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import '../data/models/transaction_model.dart';
import '../data/models/category_model.dart';
import '../data/models/reminder_model.dart';
import '../data/repositories/hive_transaction_repository.dart';
import '../data/repositories/category_repository.dart';
import '../data/repositories/reminder_repository.dart';
import '../features/expenses/presentation/pages/dashboard_page.dart';
import '../features/expenses/presentation/pages/add_expense_page.dart';
import '../features/expenses/presentation/pages/report_page.dart';
import '../features/categories/presentation/pages/category_list_page.dart';
import '../features/reminders/presentation/pages/add_edit_reminder_page.dart';
import '../features/expenses/presentation/pages/reminder_list_page.dart'; // Impor baru

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    final darkTheme = ThemeData.dark().copyWith(
      primaryColor: const Color(0xFF0A191E),
      scaffoldBackgroundColor: const Color(0xFF0A191E),
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.cyan,
        brightness: Brightness.dark,
        primary: Colors.cyanAccent,
        secondary: Colors.cyan,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0A191E),
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF1A2C33),
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF1A2C33),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.cyan,
          foregroundColor: Colors.black,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );

    return MultiProvider(
      providers: [
        Provider(create: (_) => HiveTransactionRepository(Hive.box<TransactionModel>('transactions'))),
        Provider(create: (_) => CategoryRepository(Hive.box<CategoryModel>('categories'))),
        Provider(create: (_) => ReminderRepository(Hive.box<ReminderModel>('reminders'))),
      ],
      child: MaterialApp(
        title: 'FinBuddy',
        theme: darkTheme,
        debugShowCheckedModeBanner: false,
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('id', 'ID'),
        ],
        locale: const Locale('id', 'ID'),
        initialRoute: '/',
        onGenerateRoute: (settings) {
          switch (settings.name) {
            case '/':
              return MaterialPageRoute(builder: (_) => const DashboardPage());
            case '/add':
              final transactionToEdit = settings.arguments as TransactionModel?;
              return MaterialPageRoute(
                builder: (_) => AddTransactionPage(transaction: transactionToEdit),
              );
            case '/reports':
              return MaterialPageRoute(builder: (_) => const ReportPage());
            case '/categories':
              return MaterialPageRoute(builder: (_) => const CategoryListPage());
            case '/add_reminder':
              final reminderToEdit = settings.arguments as ReminderModel?;
              return MaterialPageRoute(
                builder: (_) => AddEditReminderPage(reminder: reminderToEdit),
              );
            case '/reminders': // Rute baru
              return MaterialPageRoute(builder: (_) => const ReminderListPage());
            default:
              return MaterialPageRoute(builder: (_) => const DashboardPage());
          }
        },
      ),
    );
  }
}
