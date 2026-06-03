import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/pet_model.dart';
import '../../models/owner_model.dart';
import '../../models/medical_record_model.dart';
import '../../core/document_id_service.dart';

class PetProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<PetModel> _pets = [];
  List<PetModel> get pets => _pets;

  List<OwnerModel> _owners = [];
  List<OwnerModel> get owners => _owners;
  // --- BAGIAN REKAM MEDIS ---

  List<MedicalRecordModel> _medicalRecords = [];
  List<MedicalRecordModel> get medicalRecords => _medicalRecords;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // 1. Mengambil data Pemilik dan Hewan sekaligus
  // 1. Mengambil data Pemilik dan Hewan sekaligus secara PARALEL
  Future<void> fetchData() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Future.wait akan menjalankan kedua perintah ini secara bersamaan
      // Ini akan memangkas waktu loading secara drastis
      final results = await Future.wait([
        _firestore.collection('owners').get(),
        _firestore.collection('pets').get(),
      ]);

      // results[0] adalah hasil dari 'owners'
      final ownerSnap = results[0];
      // results[1] adalah hasil dari 'pets'
      final petSnap = results[1];

      _owners = ownerSnap.docs
          .map((doc) => OwnerModel.fromMap(doc.data(), doc.id))
          .toList();
      _pets = petSnap.docs
          .map((doc) => PetModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      debugPrint("Gagal mengambil data: $e");
    }

    _isLoading = false;
    notifyListeners();
  }

  // 2. Fungsi menambah Pemilik Baru (Mengembalikan ID Pemilik)
  Future<String?> addOwner(OwnerModel owner) async {
    try {
      final id = await DocumentIdService.instance
          .generate(OwnerModel.collection);
      await _firestore
          .collection(OwnerModel.collection)
          .doc(id)
          .set(owner.toMap());
      return id;
    } catch (e) {
      debugPrint("Gagal menambah pemilik: $e");
      return null;
    }
  }

  // 3. Fungsi menambah Hewan
  Future<bool> addPet(PetModel pet) async {
    try {
      final id =
          await DocumentIdService.instance.generate(PetModel.collection);
      await _firestore.collection(PetModel.collection).doc(id).set(pet.toMap());
      await fetchData(); // Refresh data setelah berhasil
      return true;
    } catch (e) {
      debugPrint("Gagal menambah hewan: $e");
      return false;
    }
  }

  // 4. Fungsi bantuan untuk mencari nama pemilik berdasarkan ID
  String getOwnerName(String ownerId) {
    try {
      return _owners.firstWhere((owner) => owner.id == ownerId).name;
    } catch (e) {
      return 'Pemilik Tidak Diketahui';
    }
  }

  // Fungsi untuk mengambil riwayat medis berdasarkan ID Peliharaan
  Future<void> fetchMedicalRecords(String petId) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Mencari rekam medis yang 'petId'-nya cocok dengan hewan yang sedang dibuka
      final snapshot = await _firestore
          .collection('medical_records')
          .where('petId', isEqualTo: petId)
          .get();

      _medicalRecords = snapshot.docs
          .map((doc) => MedicalRecordModel.fromMap(doc.data(), doc.id))
          .toList();

      // Mengurutkan data di dalam aplikasi agar yang terbaru (tanggalnya) muncul di atas
      _medicalRecords.sort((a, b) => b.checkupDate.compareTo(a.checkupDate));
    } catch (e) {
      debugPrint("Gagal mengambil rekam medis: $e");
    }

    _isLoading = false;
    notifyListeners();
  }

  // Fungsi untuk menyimpan Rekam Medis baru
  Future<bool> addMedicalRecord(MedicalRecordModel record) async {
    try {
      final id = await DocumentIdService.instance
          .generate(MedicalRecordModel.collection);
      await _firestore
          .collection(MedicalRecordModel.collection)
          .doc(id)
          .set(record.toMap());
      record.id = id;

      // POTONG STOK BANYAK OBAT
      for (var med in record.prescribedMedicines) {
        final invRef = _firestore.collection('inventory').doc(med.medicineId);
        await _firestore.runTransaction((transaction) async {
          final snapshot = await transaction.get(invRef);
          if (snapshot.exists) {
            int currentStock = (snapshot.data()?['stock'] ?? 0).toInt();
            transaction.update(invRef, {'stock': currentStock - med.qty});
          }
        });
      }

      await fetchMedicalRecords(record.petId);
      return true;
    } catch (e) {
      debugPrint("Error Add: $e");
      return false;
    }
  }

  // Mengambil objek Owner lengkap berdasarkan ID
  OwnerModel? getOwnerById(String ownerId) {
    try {
      return _owners.firstWhere((owner) => owner.id == ownerId);
    } catch (e) {
      return null;
    }
  }

  // Fungsi Update Data Pemilik
  Future<bool> updateOwner(OwnerModel owner) async {
    try {
      await _firestore.collection('owners').doc(owner.id).update(owner.toMap());
      return true;
    } catch (e) {
      debugPrint("Gagal update pemilik: $e");
      return false;
    }
  }

  // Fungsi Update Data Hewan
  Future<bool> updatePet(PetModel pet) async {
    try {
      await _firestore.collection('pets').doc(pet.id).update(pet.toMap());
      await fetchData(); // Refresh data utama agar perubahan langsung terlihat di list
      return true;
    } catch (e) {
      debugPrint("Gagal update hewan: $e");
      return false;
    }
  }

  // Fungsi Update Rekam Medis
  Future<bool> updateMedicalRecord(
    MedicalRecordModel oldRecord,
    MedicalRecordModel newRecord,
  ) async {
    try {
      // CARA PALING AMAN:
      // 1. Kembalikan semua stok obat LAMA ke gudang
      for (var oldMed in oldRecord.prescribedMedicines) {
        final ref = _firestore.collection('inventory').doc(oldMed.medicineId);
        final snap = await ref.get();
        if (snap.exists)
          await ref.update({
            'stock': (snap.data()?['stock'] ?? 0).toInt() + oldMed.qty,
          });
      }

      // 2. Potong kembali dengan stok obat BARU
      for (var newMed in newRecord.prescribedMedicines) {
        final ref = _firestore.collection('inventory').doc(newMed.medicineId);
        final snap = await ref.get();
        if (snap.exists)
          await ref.update({
            'stock': (snap.data()?['stock'] ?? 0).toInt() - newMed.qty,
          });
      }

      await _firestore
          .collection('medical_records')
          .doc(newRecord.id)
          .update(newRecord.toMap());
      await fetchMedicalRecords(newRecord.petId);
      return true;
    } catch (e) {
      debugPrint("Error Update: $e");
      return false;
    }
  }

  // Fungsi Hapus Rekam Medis
  // FUNGSI VOIDING (SOFT DELETE) DENGAN PENGECEKAN AMAN
  Future<bool> voidMedicalRecord(MedicalRecordModel record) async {
    try {
      await _firestore.collection('medical_records').doc(record.id).update({
        'isVoid': true,
      });

      // KEMBALIKAN STOK SEMUA OBAT
      for (var med in record.prescribedMedicines) {
        final invRef = _firestore.collection('inventory').doc(med.medicineId);
        await _firestore.runTransaction((transaction) async {
          final snapshot = await transaction.get(invRef);
          if (snapshot.exists) {
            int currentStock = (snapshot.data()?['stock'] ?? 0).toInt();
            transaction.update(invRef, {'stock': currentStock + med.qty});
          }
        });
      }

      await fetchMedicalRecords(record.petId);
      return true;
    } catch (e) {
      return false;
    }
  }

  // Fungsi Hapus Pasien (Hewan) beserta seluruh rekam medisnya
  Future<bool> deletePet(String petId) async {
    try {
      // 1. Cari dan hapus semua rekam medis yang terkait dengan hewan ini
      final recordsSnap = await _firestore
          .collection('medical_records')
          .where('petId', isEqualTo: petId)
          .get();

      for (var doc in recordsSnap.docs) {
        await doc.reference.delete(); // Menghapus rekam medis satu per satu
      }

      // 2. Hapus data hewannya dari database
      await _firestore.collection('pets').doc(petId).delete();

      // 3. Refresh daftar pasien agar hewan tersebut hilang dari layar depan
      await fetchData();
      return true;
    } catch (e) {
      debugPrint("Gagal menghapus hewan: $e");
      return false;
    }
  }
}
