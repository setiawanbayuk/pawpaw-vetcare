class CartItem {
  String itemId;
  String name;         // Nama asli (untuk staff)
  String receiptName;  // Nama di nota (alias untuk pasien)
  int qty;
  double price;
  bool isMedical; // True = dari rekam medis (stok jgn dipotong), False = beli langsung (potong stok)

  CartItem({
    required this.itemId,
    required this.name,
    required this.receiptName,
    required this.qty,
    required this.price,
    this.isMedical = false, 
  });

  /// Nama yang dicetak di nota; mendukung transaksi lama tanpa receiptName.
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

// (Biarkan class CartItem tetap seperti sebelumnya)

class TransactionModel {
  static const String collection = 'transactions';
  static const String idPrefix = 'trx';

  String? id;
  DateTime date;
  List<CartItem> items;
  double totalAmount;
  String? paymentMethod;
  String? relatedMedicalRecordId;
  bool isRefunded; // BARU: Penanda apakah transaksi ini sudah dibatalkan/refund

  TransactionModel({
    this.id,
    required this.date,
    required this.items,
    required this.totalAmount,
    this.paymentMethod,
    this.relatedMedicalRecordId,
    this.isRefunded = false, // Default-nya transaksi sah (belum direfund)
  });

  factory TransactionModel.fromMap(Map<String, dynamic> data, String documentId) {
    return TransactionModel(
      id: documentId,
      date: data['date'] != null ? (data['date'] as dynamic).toDate() : DateTime.now(),
      items: (data['items'] as List<dynamic>? ?? []).map((i) => CartItem.fromMap(i)).toList(),
      totalAmount: (data['totalAmount'] ?? 0).toDouble(),
      paymentMethod: data['paymentMethod'],
      relatedMedicalRecordId: data['relatedMedicalRecordId'],
      isRefunded: data['isRefunded'] ?? false, // Ambil dari Firestore
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'date': date,
      'items': items.map((i) => i.toMap()).toList(),
      'totalAmount': totalAmount,
      'paymentMethod': paymentMethod,
      'relatedMedicalRecordId': relatedMedicalRecordId,
      'isRefunded': isRefunded, // Kirim ke Firestore
    };
  }
}