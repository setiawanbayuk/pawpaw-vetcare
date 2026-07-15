import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Format ID: `{prefix}{YY}{MM}{seq}` — contoh: `inv26061`
/// seq reset setiap bulan per koleksi.
class DocumentIdService {
  DocumentIdService._();

  static final DocumentIdService instance = DocumentIdService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const Map<String, String> prefixes = {
    FirestoreCollections.inventory: 'inv',
    FirestoreCollections.owners: 'own',
    FirestoreCollections.pets: 'pet',
    FirestoreCollections.medicalRecords: 'med',
    FirestoreCollections.transactions: 'trx',
    FirestoreCollections.reminders: 'rem',
    FirestoreCollections.users: 'usr',
  };

  Future<String> generate(String collection, {DateTime? date}) async {
    final prefix = prefixes[collection];
    if (prefix == null) {
      throw ArgumentError('Koleksi tidak dikenali: $collection');
    }

    final now = date ?? DateTime.now();
    final yy = (now.year % 100).toString().padLeft(2, '0');
    final mm = now.month.toString().padLeft(2, '0');
    final counterDocId = '$prefix$yy$mm';
    final counterRef = _firestore.collection('id_counters').doc(counterDocId);

    try {
      return await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(counterRef);
        final lastSeq = snapshot.exists
            ? (snapshot.data()?['seq'] as num?)?.toInt() ?? 0
            : 0;
        final nextSeq = lastSeq + 1;

        transaction.set(
          counterRef,
          {
            'seq': nextSeq,
            'prefix': prefix,
            'collection': collection,
            'year': now.year,
            'month': now.month,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );

        return '$counterDocId$nextSeq';
      });
    } catch (e) {
      debugPrint('DocumentIdService counter gagal ($collection): $e');
      return _fallbackId(prefix, now);
    }
  }

  /// ID cadangan jika transaksi counter diblokir rules Firestore.
  String _fallbackId(String prefix, DateTime now) {
    final yy = (now.year % 100).toString().padLeft(2, '0');
    final mm = now.month.toString().padLeft(2, '0');
    final suffix = (now.microsecondsSinceEpoch % 100000)
        .toString()
        .padLeft(5, '0');
    return '$prefix$yy$mm$suffix';
  }

  static String prefixFor(String collection) {
    return prefixes[collection] ?? '';
  }

  static bool matchesFormat(String id, String prefix) {
    if (!id.startsWith(prefix) || id.length <= prefix.length + 4) {
      return false;
    }
    final body = id.substring(prefix.length);
    if (body.length < 4) return false;
    final yy = body.substring(0, 2);
    final mm = body.substring(2, 4);
    final seq = body.substring(4);
    return int.tryParse(yy) != null &&
        int.tryParse(mm) != null &&
        int.tryParse(seq) != null &&
        int.parse(mm) >= 1 &&
        int.parse(mm) <= 12;
  }
}

class FirestoreCollections {
  static const inventory = 'inventory';
  static const owners = 'owners';
  static const pets = 'pets';
  static const medicalRecords = 'medical_records';
  static const transactions = 'transactions';
  static const reminders = 'reminders';
  static const users = 'users';
}
