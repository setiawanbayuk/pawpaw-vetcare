class OwnerModel {
  static const String collection = 'owners';
  static const String idPrefix = 'own';

  String? id;
  String name;
  String phone;
  String address; // BARU: Alamat Pemilik

  OwnerModel({
    this.id,
    required this.name,
    required this.phone,
    required this.address,
  });

  factory OwnerModel.fromMap(Map<String, dynamic> data, String documentId) {
    return OwnerModel(
      id: documentId,
      name: data['name'] ?? '',
      phone: data['phone'] ?? '',
      address: data['address'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'phone': phone,
      'address': address,
    };
  }
}