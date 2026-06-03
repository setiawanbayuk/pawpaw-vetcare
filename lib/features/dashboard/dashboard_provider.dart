import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/transaction_model.dart';

enum RevenueFilter { daily, weekly, monthly, yearly }

class RevenueDataPoint {
  final String label;
  final double amount;
  final DateTime periodStart;

  const RevenueDataPoint({
    required this.label,
    required this.amount,
    required this.periodStart,
  });
}

class DashboardProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<TransactionModel> _transactions = [];
  bool _isLoading = false;
  RevenueFilter _revenueFilter = RevenueFilter.daily;

  List<TransactionModel> get transactions => _transactions;
  bool get isLoading => _isLoading;
  RevenueFilter get revenueFilter => _revenueFilter;

  static const _monthLabels = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const _dayLabels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

  Future<void> fetchTransactions() async {
    _isLoading = true;
    notifyListeners();

    try {
      final startDate = DateTime(DateTime.now().year - 5);
      final snapshot = await _firestore
          .collection('transactions')
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .orderBy('date')
          .get();

      _transactions = snapshot.docs
          .map((doc) => TransactionModel.fromMap(doc.data(), doc.id))
          .where((tx) => !tx.isRefunded)
          .toList();
    } catch (e) {
      debugPrint('Gagal mengambil data transaksi dashboard: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  void setRevenueFilter(RevenueFilter filter) {
    if (_revenueFilter == filter) return;
    _revenueFilter = filter;
    notifyListeners();
  }

  double get todayRevenue {
    final start = _startOfDay(DateTime.now());
    final end = start.add(const Duration(days: 1));
    return _sumBetween(start, end);
  }

  List<RevenueDataPoint> get revenueChartData {
    switch (_revenueFilter) {
      case RevenueFilter.daily:
        return _dailyData();
      case RevenueFilter.weekly:
        return _weeklyData();
      case RevenueFilter.monthly:
        return _monthlyData();
      case RevenueFilter.yearly:
        return _yearlyData();
    }
  }

  double get selectedPeriodTotal =>
      revenueChartData.fold(0, (sum, point) => sum + point.amount);

  String get selectedPeriodLabel {
    switch (_revenueFilter) {
      case RevenueFilter.daily:
        return '7 hari terakhir';
      case RevenueFilter.weekly:
        return '8 minggu terakhir';
      case RevenueFilter.monthly:
        return '12 bulan terakhir';
      case RevenueFilter.yearly:
        return '5 tahun terakhir';
    }
  }

  List<RevenueDataPoint> _dailyData() {
    final now = _startOfDay(DateTime.now());
    return List.generate(7, (index) {
      final dayOffset = 6 - index;
      final start = now.subtract(Duration(days: dayOffset));
      final end = start.add(const Duration(days: 1));
      final dayLabel = _dayLabels[start.weekday - 1];
      return RevenueDataPoint(
        label: '$dayLabel\n${start.day}',
        amount: _sumBetween(start, end),
        periodStart: start,
      );
    });
  }

  List<RevenueDataPoint> _weeklyData() {
    final currentWeekStart = _startOfWeek(DateTime.now());
    return List.generate(8, (index) {
      final weekOffset = 7 - index;
      final start = currentWeekStart.subtract(Duration(days: weekOffset * 7));
      final end = start.add(const Duration(days: 7));
      final weekEnd = end.subtract(const Duration(days: 1));
      return RevenueDataPoint(
        label: '${start.day}/${start.month}\n${weekEnd.day}/${weekEnd.month}',
        amount: _sumBetween(start, end),
        periodStart: start,
      );
    });
  }

  List<RevenueDataPoint> _monthlyData() {
    final now = DateTime.now();
    return List.generate(12, (index) {
      final monthOffset = 11 - index;
      final monthDate = DateTime(now.year, now.month - monthOffset, 1);
      final start = DateTime(monthDate.year, monthDate.month, 1);
      final end = DateTime(monthDate.year, monthDate.month + 1, 1);
      return RevenueDataPoint(
        label: _monthLabels[start.month - 1],
        amount: _sumBetween(start, end),
        periodStart: start,
      );
    });
  }

  List<RevenueDataPoint> _yearlyData() {
    final currentYear = DateTime.now().year;
    return List.generate(5, (index) {
      final year = currentYear - (4 - index);
      final start = DateTime(year, 1, 1);
      final end = DateTime(year + 1, 1, 1);
      return RevenueDataPoint(
        label: year.toString(),
        amount: _sumBetween(start, end),
        periodStart: start,
      );
    });
  }

  double _sumBetween(DateTime start, DateTime end) {
    return _transactions
        .where((tx) => !tx.date.isBefore(start) && tx.date.isBefore(end))
        .fold(0.0, (sum, tx) => sum + tx.totalAmount);
  }

  DateTime _startOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  DateTime _startOfWeek(DateTime date) {
    final day = _startOfDay(date);
    return day.subtract(Duration(days: day.weekday - 1));
  }
}
