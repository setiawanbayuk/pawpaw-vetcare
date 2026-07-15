import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/owner_model.dart';
import '../../models/pet_model.dart';

/// Ambil nama pasien/pemilik untuk keperluan kasir (tanpa load seluruh PetProvider).
class BillingLookup {
  static Future<Map<String, Map<String, String>>> patientLabelsFor(
    Set<String> petIds,
  ) async {
    if (petIds.isEmpty) return {};

    final firestore = FirebaseFirestore.instance;
    final labels = <String, Map<String, String>>{};
    final ids = petIds.where((id) => id.isNotEmpty).toList();

    for (var i = 0; i < ids.length; i += 10) {
      final batch = ids.skip(i).take(10).toList();
      final petsSnapshot = await firestore
          .collection(PetModel.collection)
          .where(FieldPath.documentId, whereIn: batch)
          .get();

      final ownerIds = <String>{};
      final petsById = <String, PetModel>{};

      for (final doc in petsSnapshot.docs) {
        final pet = PetModel.fromMap(doc.data(), doc.id);
        petsById[doc.id] = pet;
        if (pet.ownerId.isNotEmpty) ownerIds.add(pet.ownerId);
      }

      final ownersById = <String, String>{};
      final ownerIdList = ownerIds.toList();
      for (var j = 0; j < ownerIdList.length; j += 10) {
        final ownerBatch = ownerIdList.skip(j).take(10).toList();
        final ownersSnapshot = await firestore
            .collection(OwnerModel.collection)
            .where(FieldPath.documentId, whereIn: ownerBatch)
            .get();
        for (final doc in ownersSnapshot.docs) {
          ownersById[doc.id] =
              OwnerModel.fromMap(doc.data(), doc.id).name;
        }
      }

      for (final entry in petsById.entries) {
        final pet = entry.value;
        labels[entry.key] = {
          'petName': pet.petName,
          'ownerName': ownersById[pet.ownerId] ?? '-',
        };
      }
    }

    for (final petId in petIds) {
      labels.putIfAbsent(
        petId,
        () => const {'petName': '-', 'ownerName': '-'},
      );
    }

    return labels;
  }
}
