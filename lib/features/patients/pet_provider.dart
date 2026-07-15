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

  List<MedicalRecordModel> _medicalRecords = [];
  List<MedicalRecordModel> get medicalRecords => _medicalRecords;

  List<MedicalRecordModel> _todaysCases = [];
  List<MedicalRecordModel> get todaysCases => _todaysCases;

  bool _isLoading = false;
  bool _isLoadingMedicalRecords = false;
  bool _isLoadingTodaysCases = false;
  bool _hasLoaded = false;

  bool get isLoading => _isLoading;
  bool get isLoadingMedicalRecords => _isLoadingMedicalRecords;
  bool get isLoadingTodaysCases => _isLoadingTodaysCases;

  Future<void> fetchData({bool force = false}) async {
    if (_isLoading) return;
    if (_hasLoaded && !force) return;

    _isLoading = true;
    notifyListeners();

    try {
      final results = await Future.wait([
        _firestore.collection('owners').get(),
        _firestore.collection('pets').get(),
      ]);

      _owners = results[0].docs
          .map((doc) => OwnerModel.fromMap(doc.data(), doc.id))
          .toList();
      _pets = results[1].docs
          .map((doc) => PetModel.fromMap(doc.data(), doc.id))
          .toList();
      _hasLoaded = true;
    } catch (e) {
      debugPrint("Gagal mengambil data: $e");
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<String> addOwner(OwnerModel owner) async {
    try {
      final id = await DocumentIdService.instance
          .generate(OwnerModel.collection);
      await _firestore
          .collection(OwnerModel.collection)
          .doc(id)
          .set(owner.toMap());
      _owners.add(OwnerModel(
        id: id,
        name: owner.name,
        phone: owner.phone,
        address: owner.address,
      ));
      notifyListeners();
      return id;
    } catch (e) {
      debugPrint("Gagal menambah pemilik: $e");
      rethrow;
    }
  }

  Future<bool> deleteOwner(String ownerId) async {
    try {
      await _firestore.collection(OwnerModel.collection).doc(ownerId).delete();
      _owners.removeWhere((owner) => owner.id == ownerId);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Gagal menghapus pemilik: $e');
      return false;
    }
  }

  Future<bool> addPet(PetModel pet) async {
    try {
      final id =
          await DocumentIdService.instance.generate(PetModel.collection);
      await _firestore.collection(PetModel.collection).doc(id).set(pet.toMap());
      _pets.add(PetModel(
        id: id,
        ownerId: pet.ownerId,
        petName: pet.petName,
        species: pet.species,
        gender: pet.gender,
        birthDate: pet.birthDate,
      ));
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint("Gagal menambah hewan: $e");
      return false;
    }
  }

  String getOwnerName(String ownerId) {
    try {
      return _owners.firstWhere((owner) => owner.id == ownerId).name;
    } catch (e) {
      return 'Pemilik Tidak Diketahui';
    }
  }

  PetModel? getPetById(String petId) {
    try {
      return _pets.firstWhere((pet) => pet.id == petId);
    } catch (_) {
      return null;
    }
  }

  Future<void> fetchTodaysCases({bool force = false}) async {
    if (_isLoadingTodaysCases) return;

    _isLoadingTodaysCases = true;
    notifyListeners();

    try {
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day);
      final end = start.add(const Duration(days: 1));

      final snapshot = await _firestore
          .collection('medical_records')
          .where('checkupDate', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('checkupDate', isLessThan: Timestamp.fromDate(end))
          .get();

      _todaysCases = snapshot.docs
          .map((doc) => MedicalRecordModel.fromMap(doc.data(), doc.id))
          .where((record) => !record.isVoid)
          .toList()
        ..sort((a, b) => b.checkupDate.compareTo(a.checkupDate));

      await _ensurePetsLoadedForCases(_todaysCases);
    } catch (e) {
      debugPrint('Gagal mengambil kasus hari ini: $e');
    }

    _isLoadingTodaysCases = false;
    notifyListeners();
  }

  Future<void> _ensurePetsLoadedForCases(List<MedicalRecordModel> cases) async {
    final missingPetIds = cases
        .map((record) => record.petId)
        .where((id) => id.isNotEmpty && getPetById(id) == null)
        .toSet();

    if (missingPetIds.isEmpty) return;

    final snapshots = await Future.wait(
      missingPetIds.map((id) => _firestore.collection('pets').doc(id).get()),
    );

    for (final doc in snapshots) {
      if (!doc.exists) continue;
      final pet = PetModel.fromMap(doc.data()!, doc.id);
      _pets.add(pet);

      final ownerLoaded = _owners.any((owner) => owner.id == pet.ownerId);
      if (!ownerLoaded && pet.ownerId.isNotEmpty) {
        final ownerDoc =
            await _firestore.collection('owners').doc(pet.ownerId).get();
        if (ownerDoc.exists) {
          _owners.add(OwnerModel.fromMap(ownerDoc.data()!, ownerDoc.id));
        }
      }
    }
  }

  /// Ambil info pasien dari cache lokal (tanpa query Firestore).
  Map<String, String> getPatientOwnerInfo(String petId) {
    if (petId.isEmpty) {
      return {'petName': 'Unknown', 'ownerName': 'Unknown'};
    }
    try {
      final pet = _pets.firstWhere((p) => p.id == petId);
      return {
        'petName': pet.petName,
        'ownerName': getOwnerName(pet.ownerId),
      };
    } catch (_) {
      return {'petName': 'Unknown', 'ownerName': 'Unknown'};
    }
  }

  Future<void> fetchMedicalRecords(String petId, {bool force = false}) async {
    if (_isLoadingMedicalRecords) return;
    if (!force &&
        _medicalRecords.isNotEmpty &&
        _medicalRecords.first.petId == petId) {
      return;
    }

    _isLoadingMedicalRecords = true;
    notifyListeners();

    try {
      final snapshot = await _firestore
          .collection('medical_records')
          .where('petId', isEqualTo: petId)
          .get();

      _medicalRecords = snapshot.docs
          .map((doc) => MedicalRecordModel.fromMap(doc.data(), doc.id))
          .toList();

      _medicalRecords.sort((a, b) => b.checkupDate.compareTo(a.checkupDate));
    } catch (e) {
      debugPrint("Gagal mengambil rekam medis: $e");
    }

    _isLoadingMedicalRecords = false;
    notifyListeners();
  }

  Future<bool> addMedicalRecord(MedicalRecordModel record) async {
    try {
      for (final med in record.prescribedMedicines) {
        final invRef = _firestore.collection('inventory').doc(med.medicineId);
        final snapshot = await invRef.get();
        if (!snapshot.exists) {
          throw Exception('Obat ${med.name} tidak ditemukan di gudang');
        }
        final currentStock = (snapshot.data()?['stock'] ?? 0).toInt();
        if (currentStock < med.qty) {
          throw Exception(
            'Stok ${med.name} tidak mencukupi (sisa: $currentStock)',
          );
        }
      }

      final id = await DocumentIdService.instance
          .generate(MedicalRecordModel.collection);
      await _firestore
          .collection(MedicalRecordModel.collection)
          .doc(id)
          .set(record.toMap());
      record.id = id;

      for (final med in record.prescribedMedicines) {
        final invRef = _firestore.collection('inventory').doc(med.medicineId);
        await _firestore.runTransaction((transaction) async {
          final snapshot = await transaction.get(invRef);
          if (!snapshot.exists) return;
          final currentStock = (snapshot.data()?['stock'] ?? 0).toInt();
          if (currentStock < med.qty) {
            throw Exception('Stok ${med.name} tidak mencukupi');
          }
          transaction.update(invRef, {'stock': currentStock - med.qty});
        });
      }

      await fetchMedicalRecords(record.petId, force: true);
      await fetchTodaysCases(force: true);
      return true;
    } catch (e) {
      debugPrint('Error Add: $e');
      return false;
    }
  }

  OwnerModel? getOwnerById(String ownerId) {
    try {
      return _owners.firstWhere((owner) => owner.id == ownerId);
    } catch (e) {
      return null;
    }
  }

  Future<bool> updateOwner(OwnerModel owner) async {
    try {
      await _firestore.collection('owners').doc(owner.id).update(owner.toMap());
      final index = _owners.indexWhere((o) => o.id == owner.id);
      if (index >= 0) {
        _owners[index] = owner;
        notifyListeners();
      }
      return true;
    } catch (e) {
      debugPrint("Gagal update pemilik: $e");
      return false;
    }
  }

  Future<bool> updatePet(PetModel pet) async {
    try {
      await _firestore.collection('pets').doc(pet.id).update(pet.toMap());
      final index = _pets.indexWhere((p) => p.id == pet.id);
      if (index >= 0) {
        _pets[index] = pet;
        notifyListeners();
      }
      return true;
    } catch (e) {
      debugPrint("Gagal update hewan: $e");
      return false;
    }
  }

  Future<bool> updateMedicalRecord(
    MedicalRecordModel oldRecord,
    MedicalRecordModel newRecord,
  ) async {
    try {
      if (oldRecord.isPaid || oldRecord.isVoid) return false;

      for (final newMed in newRecord.prescribedMedicines) {
        var oldQty = 0;
        for (final oldMed in oldRecord.prescribedMedicines) {
          if (oldMed.medicineId == newMed.medicineId) {
            oldQty = oldMed.qty;
            break;
          }
        }
        final netNeeded = newMed.qty - oldQty;
        if (netNeeded <= 0) continue;

        final snap =
            await _firestore.collection('inventory').doc(newMed.medicineId).get();
        if (!snap.exists) {
          throw Exception('Obat ${newMed.name} tidak ditemukan di gudang');
        }
        final currentStock = (snap.data()?['stock'] ?? 0).toInt();
        if (currentStock < netNeeded) {
          throw Exception(
            'Stok ${newMed.name} tidak mencukupi (sisa: $currentStock)',
          );
        }
      }

      for (final oldMed in oldRecord.prescribedMedicines) {
        final ref = _firestore.collection('inventory').doc(oldMed.medicineId);
        final snap = await ref.get();
        if (snap.exists) {
          await ref.update({
            'stock': (snap.data()?['stock'] ?? 0).toInt() + oldMed.qty,
          });
        }
      }

      for (final newMed in newRecord.prescribedMedicines) {
        final ref = _firestore.collection('inventory').doc(newMed.medicineId);
        final snap = await ref.get();
        if (snap.exists) {
          await ref.update({
            'stock': (snap.data()?['stock'] ?? 0).toInt() - newMed.qty,
          });
        }
      }

      await _firestore
          .collection('medical_records')
          .doc(newRecord.id)
          .update(newRecord.toMap());
      await fetchMedicalRecords(newRecord.petId, force: true);
      await fetchTodaysCases(force: true);
      return true;
    } catch (e) {
      debugPrint('Error Update: $e');
      return false;
    }
  }

  Future<bool> voidMedicalRecord(MedicalRecordModel record) async {
    try {
      if (record.isPaid || record.isVoid) return false;
      await _firestore.collection('medical_records').doc(record.id).update({
        'isVoid': true,
      });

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

      await fetchMedicalRecords(record.petId, force: true);
      await fetchTodaysCases(force: true);
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> deletePet(String petId) async {
    try {
      final recordsSnap = await _firestore
          .collection('medical_records')
          .where('petId', isEqualTo: petId)
          .get();

      for (var doc in recordsSnap.docs) {
        await doc.reference.delete();
      }

      await _firestore.collection('pets').doc(petId).delete();
      _pets.removeWhere((p) => p.id == petId);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint("Gagal menghapus hewan: $e");
      return false;
    }
  }
}
