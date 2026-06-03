import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/notification_log_model.dart';

class NotificationHistoryService {
  static const _storageKey = 'notification_history';

  Future<List<NotificationLogModel>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_storageKey) ?? [];
    return raw
        .map((item) => NotificationLogModel.fromJson(jsonDecode(item)))
        .toList()
      ..sort((a, b) => b.receivedAt.compareTo(a.receivedAt));
  }

  Future<void> addEntry(NotificationLogModel entry) async {
    final prefs = await SharedPreferences.getInstance();
    final history = await loadHistory();

    final exists = history.any(
      (item) =>
          item.reminderId == entry.reminderId &&
          item.receivedAt.difference(entry.receivedAt).inMinutes.abs() < 1,
    );
    if (exists) return;

    history.insert(0, entry);
    await _save(prefs, history);
  }

  Future<void> markAsRead(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final history = await loadHistory();
    for (final item in history) {
      if (item.id == id) item.isRead = true;
    }
    await _save(prefs, history);
  }

  Future<void> markAllAsRead() async {
    final prefs = await SharedPreferences.getInstance();
    final history = await loadHistory();
    for (final item in history) {
      item.isRead = true;
    }
    await _save(prefs, history);
  }

  Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }

  Future<int> unreadCount() async {
    final history = await loadHistory();
    return history.where((item) => !item.isRead).length;
  }

  Future<void> _save(
    SharedPreferences prefs,
    List<NotificationLogModel> history,
  ) async {
    final encoded = history.map((item) => jsonEncode(item.toJson())).toList();
    await prefs.setStringList(_storageKey, encoded);
  }
}
