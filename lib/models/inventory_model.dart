class InventoryModel {
  static const String collection = 'inventory';
  static const String idPrefix = 'inv';

  String? id;
  String name;
  String alias;
  String category;
  String unit;
  int stock;
  double purchasePrice;
  double sellingPrice;

  InventoryModel({
    this.id,
    required this.name,
    this.alias = '',
    required this.category,
    required this.unit,
    required this.stock,
    this.purchasePrice = 0,
    required this.sellingPrice,
  });

  String get receiptName => alias.trim().isNotEmpty ? alias.trim() : name;

  double get marginAmount => sellingPrice - purchasePrice;

  double get marginPercent =>
      purchasePrice > 0 ? (marginAmount / purchasePrice) * 100 : 0;

  factory InventoryModel.fromMap(Map<String, dynamic> data, String documentId) {
    return InventoryModel(
      id: documentId,
      name: data['name'] ?? '',
      alias: data['alias'] ?? '',
      category: data['category'] ?? 'Lainnya',
      unit: data['unit'] ?? 'Pcs',
      stock: (data['stock'] ?? 0).toInt(),
      purchasePrice: (data['purchasePrice'] ?? 0).toDouble(),
      sellingPrice: (data['sellingPrice'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'alias': alias,
      'category': category,
      'unit': unit,
      'stock': stock,
      'purchasePrice': purchasePrice,
      'sellingPrice': sellingPrice,
    };
  }
}
