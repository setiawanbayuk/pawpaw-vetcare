import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/local_notification_service.dart';
import '../../core/notification_history_service.dart';
import '../../models/notification_log_model.dart';
import '../../models/patient_reminder_model.dart';
import '../../core/document_id_service.dart';

class ReminderProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final LocalNotificationService _notificationService =
      LocalNotificationService.instance;
  final NotificationHistoryService _historyService =
      NotificationHistoryService();

  List<PatientReminderModel> _reminders = [];
  List<NotificationLogModel> _notificationHistory = [];

  bool _isLoading = false;
  bool _hasLoaded = false;

  List<PatientReminderModel> get reminders => _reminders;
  List<NotificationLogModel> get notificationHistory => _notificationHistory;
  bool get isLoading => _isLoading;

  List<PatientReminderModel> get upcomingReminders =>
      _reminders.where((r) => r.isUpcoming).toList()
        ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

  List<PatientReminderModel> get overdueReminders =>
      _reminders.where((r) => r.isOverdue).toList()
        ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

  int get unreadNotificationCount =>
      _notificationHistory.where((n) => !n.isRead).length;

  List<PatientReminderModel> remindersForPet(String petId) {
    return _reminders
        .where((r) => r.petId == petId && !r.isCompleted)
        .toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  }

  Future<void> initialize() async {
    await _notificationService.initialize(onTap: _handleNotificationTap);
  }

  Future<void> fetchReminders({bool force = false}) async {
    if (_isLoading) return;
    if (_hasLoaded && !force) return;

    _isLoading = true;
    notifyListeners();

    try {
      final snapshot = await _firestore
          .collection('reminders')
          .orderBy('scheduledAt')
          .get();

      _reminders = snapshot.docs
          .map((doc) => PatientReminderModel.fromMap(doc.data(), doc.id))
          .toList();

      await _syncDeliveredReminders();
      await _notificationService.rescheduleAll(upcomingReminders);
      _hasLoaded = true;
    } catch (e) {
      debugPrint('Gagal mengambil pengingat: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadNotificationHistory() async {
    _notificationHistory = await _historyService.loadHistory();
    notifyListeners();
  }

  Future<bool> addReminder(PatientReminderModel reminder) async {
    try {
      final id = await DocumentIdService.instance
          .generate(PatientReminderModel.collection);
      await _firestore
          .collection(PatientReminderModel.collection)
          .doc(id)
          .set(reminder.toMap());
      final saved = PatientReminderModel(
        id: id,
        petId: reminder.petId,
        petName: reminder.petName,
        ownerName: reminder.ownerName,
        title: reminder.title,
        message: reminder.message,
        scheduledAt: reminder.scheduledAt,
        type: reminder.type,
        notificationId: reminder.notificationId,
      );

      await _notificationService.scheduleReminder(saved);
      await fetchReminders();
      return true;
    } catch (e) {
      debugPrint('Gagal menambah pengingat: $e');
      return false;
    }
  }

  Future<bool> completeReminder(PatientReminderModel reminder) async {
    if (reminder.id == null) return false;

    try {
      await _firestore.collection('reminders').doc(reminder.id).update({
        'isCompleted': true,
      });
      await _notificationService.cancelReminder(reminder.notificationId);
      await fetchReminders();
      return true;
    } catch (e) {
      debugPrint('Gagal menyelesaikan pengingat: $e');
      return false;
    }
  }

  Future<bool> deleteReminder(PatientReminderModel reminder) async {
    if (reminder.id == null) return false;

    try {
      await _firestore.collection('reminders').doc(reminder.id).delete();
      await _notificationService.cancelReminder(reminder.notificationId);
      await fetchReminders();
      return true;
    } catch (e) {
      debugPrint('Gagal menghapus pengingat: $e');
      return false;
    }
  }

  Future<void> markNotificationAsRead(String id) async {
    await _historyService.markAsRead(id);
    await loadNotificationHistory();
  }

  Future<void> markAllNotificationsAsRead() async {
    await _historyService.markAllAsRead();
    await loadNotificationHistory();
  }

  Future<void> clearNotificationHistory() async {
    await _historyService.clearHistory();
    await loadNotificationHistory();
  }

  Future<void> deleteRemindersForPet(String petId) async {
    final petReminders =
        _reminders.where((r) => r.petId == petId).toList();
    for (final reminder in petReminders) {
      await deleteReminder(reminder);
    }
  }

  int generateNotificationId() {
    return DateTime.now().millisecondsSinceEpoch.remainder(1000000000);
  }

  Future<void> _syncDeliveredReminders() async {
    final now = DateTime.now();
    for (final reminder in _reminders) {
      if (reminder.isCompleted || reminder.id == null) continue;
      if (reminder.scheduledAt.isAfter(now)) continue;

      await _logNotification(
        reminderId: reminder.id!,
        petId: reminder.petId,
        petName: reminder.petName,
        title: reminder.title,
        body: reminder.message,
        receivedAt: reminder.scheduledAt,
      );
    }
  }

  void _handleNotificationTap(String? payload) {
    if (payload == null || payload.isEmpty) return;

    try {
      final data = jsonDecode(payload) as Map<String, dynamic>;
      _logNotification(
        reminderId: data['reminderId']?.toString() ?? '',
        petId: data['petId']?.toString() ?? '',
        petName: data['petName']?.toString() ?? '',
        title: data['title']?.toString() ?? 'Pengingat Pasien',
        body: data['body']?.toString() ?? '',
        receivedAt: DateTime.now(),
      );
    } catch (e) {
      debugPrint('Payload notifikasi tidak valid: $e');
    }
  }

  Future<void> _logNotification({
    required String reminderId,
    required String petId,
    required String petName,
    required String title,
    required String body,
    required DateTime receivedAt,
  }) async {
    final entry = NotificationLogModel(
      id: '${reminderId}_${receivedAt.millisecondsSinceEpoch}',
      reminderId: reminderId,
      petId: petId,
      petName: petName,
      title: title,
      body: body,
      receivedAt: receivedAt,
    );

    await _historyService.addEntry(entry);
    await loadNotificationHistory();
  }
}
