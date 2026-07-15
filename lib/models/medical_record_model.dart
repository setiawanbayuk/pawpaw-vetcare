// KELAS BARU: Untuk menyimpan detail per-item obat
class PrescribedMedicine {
  String medicineId;
  String name;
  int qty;

  PrescribedMedicine({required this.medicineId, required this.name, required this.qty});

  factory PrescribedMedicine.fromMap(Map<String, dynamic> map) {
    return PrescribedMedicine(
      medicineId: map['medicineId'] ?? '',
      name: map['name'] ?? '',
      qty: map['qty'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
    'medicineId': medicineId,
    'name': name,
    'qty': qty,
  };
}

// MODEL REKAM MEDIS UTAMA
class MedicalRecordModel {
  static const String collection = 'medical_records';
  static const String idPrefix = 'med';

  String? id;
  String petId;
  DateTime checkupDate;
  String anamnesis;
  String diagnosis;
  String treatment;
  
  // KETIGA VARIABEL LAMA KITA HAPUS, DIGANTI MENJADI LIST INI:
  List<PrescribedMedicine> prescribedMedicines; 
  
  bool isVoid;
  double weight;
  double temperature;
  bool isPaid;
  String? linkedTransactionId;

  MedicalRecordModel({
    this.id,
    required this.petId,
    required this.checkupDate,
    required this.anamnesis,
    required this.diagnosis,
    required this.treatment,
    required this.prescribedMedicines, // BARU
    this.isVoid = false,
    required this.weight,
    required this.temperature,
    this.isPaid = false,
    this.linkedTransactionId,
  });

  // Getter bantuan agar teks daftar obat bisa ditampilkan mudah di layar profil
  String get medicineText {
    if (prescribedMedicines.isEmpty) return '-';
    return prescribedMedicines.map((m) => '${m.name} (${m.qty})').join(', ');
  }

  factory MedicalRecordModel.fromMap(Map<String, dynamic> data, String documentId) {
    return MedicalRecordModel(
      id: documentId,
      petId: data['petId'] ?? '',
      checkupDate: data['checkupDate'] != null ? (data['checkupDate'] as dynamic).toDate() : DateTime.now(),
      anamnesis: data['anamnesis'] ?? '',
      diagnosis: data['diagnosis'] ?? '',
      treatment: data['treatment'] ?? '',
      // Parsing list obat dari Firebase
      prescribedMedicines: (data['prescribedMedicines'] as List<dynamic>? ?? [])
          .map((item) => PrescribedMedicine.fromMap(item))
          .toList(),
      isVoid: data['isVoid'] ?? false,
      weight: (data['weight'] ?? 0).toDouble(),
      temperature: (data['temperature'] ?? 0).toDouble(),
      isPaid: data['isPaid'] ?? false,
      linkedTransactionId: data['linkedTransactionId'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'petId': petId,
      'checkupDate': checkupDate,
      'anamnesis': anamnesis,
      'diagnosis': diagnosis,
      'treatment': treatment,
      // Mengubah list objek menjadi Map agar bisa disimpan di Firebase
      'prescribedMedicines': prescribedMedicines.map((m) => m.toMap()).toList(),
      'isVoid': isVoid,
      'weight': weight,
      'temperature': temperature,
      'isPaid': isPaid,
      if (linkedTransactionId != null) 'linkedTransactionId': linkedTransactionId,
    };
  }
}