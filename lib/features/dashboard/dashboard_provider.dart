import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/inventory_model.dart';
import '../../models/transaction_model.dart';

enum RevenueFilter { daily, weekly, monthly, yearly }

class RevenueDataPoint {
  final String label;
  final double amount;
  final double profit;
  final DateTime periodStart;

  const RevenueDataPoint({
    required this.label,
    required this.amount,
    this.profit = 0,
    required this.periodStart,
  });

  RevenueDataPoint withProfit(double profit) {
    return RevenueDataPoint(
      label: label,
      amount: amount,
      profit: profit,
      periodStart: periodStart,
    );
  }
}

class DashboardProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<TransactionModel> _transactions = [];
  bool _isLoading = false;
  bool _hasLoaded = false;
  RevenueFilter _revenueFilter = RevenueFilter.daily;

  List<RevenueDataPoint>? _cachedChartData;
  RevenueFilter? _cachedChartFilter;

  List<TransactionModel> get transactions => _transactions;
  bool get isLoading => _isLoading;
  RevenueFilter get revenueFilter => _revenueFilter;

  List<TransactionModel> get outstandingTransactions => _transactions
      .where((tx) => tx.hasOutstanding)
      .toList()
    ..sort((a, b) => b.date.compareTo(a.date));

  double get totalOutstanding =>
      outstandingTransactions.fold(0.0, (sum, tx) => sum + tx.balanceDue);

  int get outstandingCount => outstandingTransactions.length;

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

  Future<void> fetchTransactions({bool force = false}) async {
    if (_isLoading) return;
    if (_hasLoaded && !force) return;

    _isLoading = true;
    notifyListeners();

    try {
      final startDate = DateTime(DateTime.now().year - 2);
      final snapshot = await _firestore
          .collection('transactions')
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .orderBy('date')
          .get();

      _transactions = snapshot.docs
          .map((doc) => TransactionModel.fromMap(doc.data(), doc.id))
          .where((tx) => !tx.isRefunded)
          .toList();
      _invalidateChartCache();
      _hasLoaded = true;
    } catch (e) {
      debugPrint('Gagal mengambil data transaksi dashboard: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  void setRevenueFilter(RevenueFilter filter) {
    if (_revenueFilter == filter) return;
    _revenueFilter = filter;
    _invalidateChartCache();
    notifyListeners();
  }

  void _invalidateChartCache() {
    _cachedChartData = null;
    _cachedChartFilter = null;
  }

  double get todayRevenue {
    final start = _startOfDay(DateTime.now());
    final end = start.add(const Duration(days: 1));
    return _sumBetween(start, end);
  }

  double todayProfit(Map<String, double> purchasePricesByItemId) {
    final start = _startOfDay(DateTime.now());
    final end = start.add(const Duration(days: 1));
    return _profitBetween(start, end, purchasePricesByItemId);
  }

  double selectedPeriodProfit(Map<String, double> purchasePricesByItemId) {
    final now = DateTime.now();
    late final DateTime start;
    late final DateTime end;

    switch (_revenueFilter) {
      case RevenueFilter.daily:
        start = _startOfDay(now).subtract(const Duration(days: 6));
        end = _startOfDay(now).add(const Duration(days: 1));
      case RevenueFilter.weekly:
        start = _startOfWeek(now).subtract(const Duration(days: 7 * 7));
        end = _startOfWeek(now).add(const Duration(days: 7));
      case RevenueFilter.monthly:
        start = DateTime(now.year, now.month - 11, 1);
        end = DateTime(now.year, now.month + 1, 1);
      case RevenueFilter.yearly:
        start = DateTime(now.year - 4, 1, 1);
        end = DateTime(now.year + 1, 1, 1);
    }

    return _profitBetween(start, end, purchasePricesByItemId);
  }

  static Map<String, double> purchasePriceMap(List<InventoryModel> items) {
    return {
      for (final item in items)
        if (item.id != null) item.id!: item.purchasePrice,
    };
  }

  List<RevenueDataPoint> get revenueChartData {
    if (_cachedChartData != null && _cachedChartFilter == _revenueFilter) {
      return _cachedChartData!;
    }

    final data = switch (_revenueFilter) {
      RevenueFilter.daily => _dailyData(),
      RevenueFilter.weekly => _weeklyData(),
      RevenueFilter.monthly => _monthlyData(),
      RevenueFilter.yearly => _yearlyData(),
    };

    _cachedChartData = data;
    _cachedChartFilter = _revenueFilter;
    return data;
  }

  List<RevenueDataPoint> chartDataWithProfit(
    Map<String, double> purchasePricesByItemId,
  ) {
    return revenueChartData.map((point) {
      final end = _periodEnd(point.periodStart, _revenueFilter);
      return point.withProfit(
        _profitBetween(point.periodStart, end, purchasePricesByItemId),
      );
    }).toList();
  }

  DateTime _periodEnd(DateTime start, RevenueFilter filter) {
    switch (filter) {
      case RevenueFilter.daily:
        return start.add(const Duration(days: 1));
      case RevenueFilter.weekly:
        return start.add(const Duration(days: 7));
      case RevenueFilter.monthly:
        return DateTime(start.year, start.month + 1, 1);
      case RevenueFilter.yearly:
        return DateTime(start.year + 1, 1, 1);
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
    return _transactions.fold(0.0, (sum, tx) {
      if (tx.isRefunded) return sum;
      return sum + _collectedBetween(tx, start, end);
    });
  }

  double _collectedBetween(
    TransactionModel tx,
    DateTime start,
    DateTime end,
  ) {
    if (tx.payments.isNotEmpty) {
      return tx.payments
          .where((p) => !p.date.isBefore(start) && p.date.isBefore(end))
          .fold(0.0, (sum, p) => sum + p.amount);
    }

    if (!tx.date.isBefore(start) && tx.date.isBefore(end)) {
      return tx.totalAmount;
    }

    return 0;
  }

  double _profitBetween(
    DateTime start,
    DateTime end,
    Map<String, double> purchasePricesByItemId,
  ) {
    return _transactions.fold(0.0, (total, tx) {
      if (tx.isRefunded) return total;

      final collected = _collectedBetween(tx, start, end);
      if (collected <= 0 || tx.totalAmount <= 0) return total;

      var fullProfit = 0.0;
      for (final item in tx.items) {
        final cost = purchasePricesByItemId[item.itemId] ?? 0;
        if (cost > 0) {
          fullProfit += (item.price - cost) * item.qty;
        }
      }

      return total + fullProfit * (collected / tx.totalAmount);
    });
  }

  DateTime _startOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  DateTime _startOfWeek(DateTime date) {
    final day = _startOfDay(date);
    return day.subtract(Duration(days: day.weekday - 1));
  }
}
