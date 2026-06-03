class InventoryModel {
  static const String collection = 'inventory';
  static const String idPrefix = 'inv';

  String? id;
  String name;           // Nama barang / obat (internal, untuk staff)
  String alias;          // Nama tampilan di nota (disembunyikan dari pasien)
  String category;       // Kategori: 'Obat', 'Makanan', 'Aksesoris', dll
  String unit;           // Satuan: 'Botol', 'Strip', 'Tablet', 'Kg', 'Pcs'
  int stock;             // Sisa stok saat ini
  double sellingPrice;   // Harga jual ke pelanggan/pasien

  InventoryModel({
    this.id,
    required this.name,
    this.alias = '',
    required this.category,
    required this.unit,
    required this.stock,
    required this.sellingPrice,
  });

  /// Nama yang dicetak di nota; fallback ke nama asli jika alias kosong.
  String get receiptName => alias.trim().isNotEmpty ? alias.trim() : name;

  // Mengubah data dari Firebase (Map) menjadi Objek InventoryModel
  factory InventoryModel.fromMap(Map<String, dynamic> data, String documentId) {
    return InventoryModel(
      id: documentId,
      name: data['name'] ?? '',
      alias: data['alias'] ?? '',
      category: data['category'] ?? 'Lainnya',
      unit: data['unit'] ?? 'Pcs',
      stock: data['stock'] ?? 0,
      sellingPrice: (data['sellingPrice'] ?? 0).toDouble(),
    );
  }

  // Mengubah Objek InventoryModel menjadi Map untuk dikirim ke Firebase
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'alias': alias,
      'category': category,
      'unit': unit,
      'stock': stock,
      'sellingPrice': sellingPrice,
    };
  }
}