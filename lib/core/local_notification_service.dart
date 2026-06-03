import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/patient_reminder_model.dart';

typedef NotificationTapHandler = void Function(String? payload);

class LocalNotificationService {
  LocalNotificationService._();
  static final LocalNotificationService instance = LocalNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  NotificationTapHandler? _onTap;

  Future<void> initialize({NotificationTapHandler? onTap}) async {
    if (_initialized) return;
    _onTap = onTap;

    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (response) {
        _onTap?.call(response.payload);
      },
    );

    if (!kIsWeb) {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();
    }

    _initialized = true;
  }

  Future<void> scheduleReminder(PatientReminderModel reminder) async {
    if (!_initialized || kIsWeb) return;
    if (reminder.isCompleted) return;
    if (!reminder.scheduledAt.isAfter(DateTime.now())) return;

    final scheduledDate = tz.TZDateTime.from(reminder.scheduledAt, tz.local);
    final payload = jsonEncode({
      'reminderId': reminder.id,
      'petId': reminder.petId,
      'petName': reminder.petName,
      'title': reminder.title,
      'body': reminder.message,
    });

    const androidDetails = AndroidNotificationDetails(
      'patient_reminders',
      'Pengingat Pasien',
      channelDescription: 'Notifikasi jadwal kontrol dan vaksin pasien',
      importance: Importance.high,
      priority: Priority.high,
    );

    await _plugin.zonedSchedule(
      id: reminder.notificationId,
      title: reminder.title,
      body: reminder.message,
      scheduledDate: scheduledDate,
      notificationDetails: const NotificationDetails(android: androidDetails),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: payload,
    );
  }

  Future<void> cancelReminder(int notificationId) async {
    if (!_initialized || kIsWeb) return;
    await _plugin.cancel(id: notificationId);
  }

  Future<void> rescheduleAll(List<PatientReminderModel> reminders) async {
    if (!_initialized || kIsWeb) return;
    await _plugin.cancelAll();
    for (final reminder in reminders) {
      if (reminder.isUpcoming) {
        await scheduleReminder(reminder);
      }
    }
  }

  Future<void> showInstantNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_initialized || kIsWeb) return;

    const androidDetails = AndroidNotificationDetails(
      'patient_reminders',
      'Pengingat Pasien',
      channelDescription: 'Notifikasi jadwal kontrol dan vaksin pasien',
      importance: Importance.high,
      priority: Priority.high,
    );

    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(android: androidDetails),
      payload: payload,
    );
  }
}
