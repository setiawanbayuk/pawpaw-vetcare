import 'package:cloud_firestore/cloud_firestore.dart';

enum PaymentStatus {
  lunas,
  cicilan,
  belumBayar;

  String get label => switch (this) {
        PaymentStatus.lunas => 'Lunas',
        PaymentStatus.cicilan => 'Cicilan',
        PaymentStatus.belumBayar => 'Belum Bayar',
      };

  String get firestoreValue => switch (this) {
        PaymentStatus.lunas => 'lunas',
        PaymentStatus.cicilan => 'cicilan',
        PaymentStatus.belumBayar => 'belum_bayar',
      };

  static PaymentStatus fromString(String? value) {
    return switch (value) {
      'cicilan' => PaymentStatus.cicilan,
      'belum_bayar' => PaymentStatus.belumBayar,
      _ => PaymentStatus.lunas,
    };
  }

  static PaymentStatus fromAmounts({
    required double totalAmount,
    required double amountPaid,
  }) {
    if (amountPaid <= 0) return PaymentStatus.belumBayar;
    if (amountPaid + 0.009 >= totalAmount) return PaymentStatus.lunas;
    return PaymentStatus.cicilan;
  }
}

class PaymentEntry {
  final double amount;
  final String method;
  final DateTime date;
  final String? note;

  const PaymentEntry({
    required this.amount,
    required this.method,
    required this.date,
    this.note,
  });

  Map<String, dynamic> toMap() => {
        'amount': amount,
        'method': method,
        'date': Timestamp.fromDate(date),
        if (note != null && note!.isNotEmpty) 'note': note,
      };

  factory PaymentEntry.fromMap(Map<String, dynamic> map) => PaymentEntry(
        amount: (map['amount'] ?? 0).toDouble(),
        method: map['method'] ?? 'Tunai',
        date: TransactionModel.parseDate(map['date']),
        note: map['note'],
      );
}

class CartItem {
  String itemId;
  String name;
  String receiptName;
  int qty;
  double price;
  bool isMedical;

  CartItem({
    required this.itemId,
    required this.name,
    required this.receiptName,
    required this.qty,
    required this.price,
    this.isMedical = false,
  });

  String get nameForReceipt =>
      receiptName.trim().isNotEmpty ? receiptName.trim() : name;

  Map<String, dynamic> toMap() => {
        'itemId': itemId,
        'name': name,
        'receiptName': receiptName,
        'qty': qty,
        'price': price,
        'isMedical': isMedical,
      };

  factory CartItem.fromMap(Map<String, dynamic> map) => CartItem(
        itemId: map['itemId'] ?? '',
        name: map['name'] ?? '',
        receiptName: map['receiptName'] ?? map['name'] ?? '',
        qty: map['qty'] ?? 1,
        price: (map['price'] ?? 0).toDouble(),
        isMedical: map['isMedical'] ?? false,
      );
}

class TransactionModel {
  static const String collection = 'transactions';
  static const String idPrefix = 'trx';

  String? id;
  DateTime date;
  List<CartItem> items;
  double totalAmount;
  String? paymentMethod;
  String? relatedMedicalRecordId;
  bool isRefunded;
  double amountPaid;
  PaymentStatus paymentStatus;
  List<PaymentEntry> payments;
  String? customerNote;

  TransactionModel({
    this.id,
    required this.date,
    required this.items,
    required this.totalAmount,
    this.paymentMethod,
    this.relatedMedicalRecordId,
    this.isRefunded = false,
    double? amountPaid,
    PaymentStatus? paymentStatus,
    List<PaymentEntry>? payments,
    this.customerNote,
  })  : amountPaid = amountPaid ?? totalAmount,
        payments = payments ?? const [],
        paymentStatus = paymentStatus ??
            PaymentStatus.fromAmounts(
              totalAmount: totalAmount,
              amountPaid: amountPaid ?? totalAmount,
            );

  double get balanceDue =>
      isRefunded ? 0 : (totalAmount - amountPaid).clamp(0, double.infinity);

  bool get hasOutstanding => !isRefunded && balanceDue > 0.009;

  bool get isFullyPaid => !hasOutstanding;

  factory TransactionModel.fromMap(Map<String, dynamic> data, String documentId) {
    final totalAmount = (data['totalAmount'] ?? 0).toDouble();
    final hasLegacyPaymentFields =
        data.containsKey('amountPaid') || data.containsKey('paymentStatus');
    final amountPaid = hasLegacyPaymentFields
        ? (data['amountPaid'] ?? 0).toDouble()
        : totalAmount;
    final paymentStatus = hasLegacyPaymentFields
        ? PaymentStatus.fromString(data['paymentStatus'])
        : PaymentStatus.lunas;

    return TransactionModel(
      id: documentId,
      date: parseDate(data['date']),
      items: (data['items'] as List<dynamic>? ?? [])
          .map((i) => CartItem.fromMap(Map<String, dynamic>.from(i as Map)))
          .toList(),
      totalAmount: totalAmount,
      paymentMethod: data['paymentMethod'],
      relatedMedicalRecordId: data['relatedMedicalRecordId'],
      isRefunded: data['isRefunded'] ?? false,
      amountPaid: amountPaid,
      paymentStatus: paymentStatus,
      payments: (data['payments'] as List<dynamic>? ?? [])
          .map((p) => PaymentEntry.fromMap(Map<String, dynamic>.from(p as Map)))
          .toList(),
      customerNote: data['customerNote'],
    );
  }

  static DateTime parseDate(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.now();
  }

  Map<String, dynamic> toMap() {
    return {
      'date': Timestamp.fromDate(date),
      'items': items.map((i) => i.toMap()).toList(),
      'totalAmount': totalAmount,
      'paymentMethod': paymentMethod,
      'relatedMedicalRecordId': relatedMedicalRecordId,
      'isRefunded': isRefunded,
      'amountPaid': amountPaid,
      'paymentStatus': paymentStatus.firestoreValue,
      'payments': payments.map((p) => p.toMap()).toList(),
      if (customerNote != null && customerNote!.trim().isNotEmpty)
        'customerNote': customerNote!.trim(),
    };
  }

  TransactionModel copyWithPayment({
    required double newAmountPaid,
    required List<PaymentEntry> newPayments,
    String? latestPaymentMethod,
  }) {
    final status = PaymentStatus.fromAmounts(
      totalAmount: totalAmount,
      amountPaid: newAmountPaid,
    );
    return TransactionModel(
      id: id,
      date: date,
      items: items,
      totalAmount: totalAmount,
      paymentMethod: latestPaymentMethod ?? paymentMethod,
      relatedMedicalRecordId: relatedMedicalRecordId,
      isRefunded: isRefunded,
      amountPaid: newAmountPaid,
      paymentStatus: status,
      payments: newPayments,
      customerNote: customerNote,
    );
  }
}
