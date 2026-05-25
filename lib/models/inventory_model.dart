class InventoryModel {
  String? id;
  String name;           // Nama barang / obat
  String category;       // Kategori: 'Obat', 'Makanan', 'Aksesoris', dll
  String unit;           // Satuan: 'Botol', 'Strip', 'Tablet', 'Kg', 'Pcs'
  int stock;             // Sisa stok saat ini
  double sellingPrice;   // Harga jual ke pelanggan/pasien

  InventoryModel({
    this.id,
    required this.name,
    required this.category,
    required this.unit,
    required this.stock,
    required this.sellingPrice,
  });

  // Mengubah data dari Firebase (Map) menjadi Objek InventoryModel
  factory InventoryModel.fromMap(Map<String, dynamic> data, String documentId) {
    return InventoryModel(
      id: documentId,
      name: data['name'] ?? '',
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
      'category': category,
      'unit': unit,
      'stock': stock,
      'sellingPrice': sellingPrice,
    };
  }
}