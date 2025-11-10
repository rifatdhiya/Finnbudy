import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;
import '../../data/models/reminder_model.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    tz.initializeTimeZones();
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings();
    const LinuxInitializationSettings initializationSettingsLinux =
        LinuxInitializationSettings(defaultActionName: 'Open');
    final InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsDarwin,
      macOS: initializationSettingsDarwin,
      linux: initializationSettingsLinux,
    );
    await _notificationsPlugin.initialize(initializationSettings);
  }

  Future<bool> requestExactAlarmPermission() async {
    final status = await Permission.scheduleExactAlarm.request();
    return status.isGranted;
  }

  Future<void> scheduleNotification(ReminderModel reminder) async {
    if (await requestExactAlarmPermission()) {
      final tz.TZDateTime scheduledDate = tz.TZDateTime.from(reminder.dueDate, tz.local)
          .subtract(const Duration(days: 1)); 

      await _notificationsPlugin.zonedSchedule(
        int.tryParse(reminder.id.substring(0, 8)) ?? 0,
        'Pengingat Pembayaran',
        'Tagihan "${reminder.name}" akan jatuh tempo besok.',
        scheduledDate,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'reminder_channel',
            'Pengingat Pembayaran',
            channelDescription: 'Channel untuk pengingat pembayaran tagihan',
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    } else {
      // Handle the case where permission is not granted
      print("Izin alarm presisi tidak diberikan.");
      // Anda bisa menampilkan dialog atau pesan kepada pengguna di sini
    }
  }

  Future<void> cancelNotification(String reminderId) async {
    final int id = int.tryParse(reminderId.substring(0, 8)) ?? 0;
    await _notificationsPlugin.cancel(id);
  }
}
