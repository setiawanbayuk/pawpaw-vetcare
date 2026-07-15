import 'package:cloud_firestore/cloud_firestore.dart';

class PetModel {
  static const String collection = 'pets';
  static const String idPrefix = 'pet';

  String? id;
  String ownerId;
  String petName;
  String species;
  String gender; // BARU: Jantan / Betina
  DateTime birthDate; // BARU: Menggantikan umur statis

  PetModel({
    this.id,
    required this.ownerId,
    required this.petName,
    required this.species,
    required this.gender,
    required this.birthDate,
  });

  // FUNGSI PINTAR: Menghitung umur dinamis berdasarkan tanggal hari ini
  String get displayAge {
    final now = DateTime.now();
    int months = (now.year - birthDate.year) * 12 + now.month - birthDate.month;
    if (now.day < birthDate.day) months--; // Kurangi 1 bulan jika belum lewat tanggal lahirnya
    if (months < 0) months = 0;
    
    if (months >= 12) {
      int years = months ~/ 12;
      int remainingMonths = months % 12;
      return '$years thn ${remainingMonths > 0 ? '$remainingMonths bln' : ''}';
    }
    return '$months bulan';
  }

  factory PetModel.fromMap(Map<String, dynamic> data, String documentId) {
    return PetModel(
      id: documentId,
      ownerId: data['ownerId'] ?? '',
      petName: data['petName'] ?? '',
      species: data['species'] ?? '',
      gender: data['gender'] ?? '',
      birthDate: _parseBirthDate(data['birthDate']),
    );
  }

  static DateTime _parseBirthDate(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.now();
  }

  Map<String, dynamic> toMap() {
    return {
      'ownerId': ownerId,
      'petName': petName,
      'species': species,
      'gender': gender,
      'birthDate': Timestamp.fromDate(birthDate),
    };
  }
}