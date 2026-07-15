import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/transaction_model.dart';
import '../../models/inventory_model.dart';
import '../../models/medical_record_model.dart';
import '../../core/document_id_service.dart';

class PosProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<CartItem> _cart = [];
  List<CartItem> get cart => _cart;

  String? _activeMedicalRecordId;
  String? get activeMedicalRecordId => _activeMedicalRecordId;

  double get totalAmount =>
      _cart.fold(0, (sum, item) => sum + (item.price * item.qty));

  void addToCart(InventoryModel item) {
    int index = _cart.indexWhere((c) => c.itemId == item.id && !c.isMedical);
    if (index >= 0) {
      _cart[index].qty += 1;
    } else {
      _cart.add(
        CartItem(
          itemId: item.id!,
          name: item.name,
          receiptName: item.receiptName,
          qty: 1,
          price: item.sellingPrice,
          isMedical: false,
        ),
      );
    }
    notifyListeners();
  }

  bool addMedicalRecordToCart(
    MedicalRecordModel record,
    List<InventoryModel> inventoryItems,
  ) {
    if (_activeMedicalRecordId != null) {
      clearCart();
    }

    _activeMedicalRecordId = record.id;

    for (var prescribedMed in record.prescribedMedicines) {
      InventoryModel? matchingItem;
      try {
        matchingItem = inventoryItems.firstWhere(
          (item) => item.id == prescribedMed.medicineId,
        );
      } catch (e) {
        matchingItem = null;
      }

      if (matchingItem != null) {
        _cart.add(
          CartItem(
            itemId: prescribedMed.medicineId,
            name: '${prescribedMed.name} (Resep)',
            receiptName: matchingItem.receiptName,
            qty: prescribedMed.qty,
            price: matchingItem.sellingPrice,
            isMedical: true,
          ),
        );
      }
    }

    if (record.prescribedMedicines.isEmpty) {
      final consultationItem = _findConsultationItem(inventoryItems);
      if (consultationItem != null && consultationItem.id != null) {
        _cart.add(
          CartItem(
            itemId: consultationItem.id!,
            name: consultationItem.name,
            receiptName: consultationItem.receiptName,
            qty: 1,
            price: consultationItem.sellingPrice,
            isMedical: false,
          ),
        );
      }
    }

    notifyListeners();
    return _cart.isNotEmpty;
  }

  InventoryModel? _findConsultationItem(List<InventoryModel> items) {
    final jasaItems =
        items.where((item) => item.category == 'Jasa').toList();
    if (jasaItems.isEmpty) return null;

    for (final item in jasaItems) {
      if (item.name.toLowerCase().contains('konsultasi')) {
        return item;
      }
    }

    return jasaItems.first;
  }

  void removeFromCart(int index) {
    _cart.removeAt(index);
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    _activeMedicalRecordId = null;
    notifyListeners();
  }

  Future<bool> checkout({
    required String paymentMethod,
    required double paidAmount,
    String? customerNote,
  }) async {
    if (_cart.isEmpty) return false;
    if (paidAmount < 0 || paidAmount > totalAmount + 0.009) return false;

    try {
      final now = DateTime.now();
      final payments = paidAmount > 0
          ? [
              PaymentEntry(
                amount: paidAmount,
                method: paymentMethod,
                date: now,
              ),
            ]
          : <PaymentEntry>[];

      final newTransaction = TransactionModel(
        date: now,
        items: List.from(_cart),
        totalAmount: totalAmount,
        paymentMethod: paymentMethod,
        relatedMedicalRecordId: _activeMedicalRecordId,
        amountPaid: paidAmount,
        paymentStatus: PaymentStatus.fromAmounts(
          totalAmount: totalAmount,
          amountPaid: paidAmount,
        ),
        payments: payments,
        customerNote: customerNote,
      );

      final transactionId = await DocumentIdService.instance
          .generate(TransactionModel.collection);

      await _firestore
          .collection(TransactionModel.collection)
          .doc(transactionId)
          .set(newTransaction.toMap());

      await _deductInventoryStock(_cart);

      if (_activeMedicalRecordId != null) {
        final medicalUpdate = <String, dynamic>{
          'linkedTransactionId': transactionId,
        };
        if (newTransaction.isFullyPaid) {
          medicalUpdate['isPaid'] = true;
        }
        await _firestore
            .collection('medical_records')
            .doc(_activeMedicalRecordId)
            .update(medicalUpdate);
      }

      clearCart();
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Gagal checkout: $e');
      return false;
    }
  }

  Future<bool> recordPayment({
    required TransactionModel transaction,
    required double amount,
    required String paymentMethod,
    String? note,
  }) async {
    if (transaction.id == null || transaction.isRefunded) return false;
    if (amount <= 0 || amount > transaction.balanceDue + 0.009) return false;

    try {
      final now = DateTime.now();
      final updatedPayments = [
        ...transaction.payments,
        PaymentEntry(
          amount: amount,
          method: paymentMethod,
          date: now,
          note: note,
        ),
      ];
      final newAmountPaid = transaction.amountPaid + amount;
      final newStatus = PaymentStatus.fromAmounts(
        totalAmount: transaction.totalAmount,
        amountPaid: newAmountPaid,
      );

      await _firestore
          .collection(TransactionModel.collection)
          .doc(transaction.id)
          .update({
        'amountPaid': newAmountPaid,
        'paymentStatus': newStatus.firestoreValue,
        'paymentMethod': paymentMethod,
        'payments': updatedPayments.map((p) => p.toMap()).toList(),
      });

      if (transaction.relatedMedicalRecordId != null &&
          newStatus == PaymentStatus.lunas) {
        await _firestore
            .collection('medical_records')
            .doc(transaction.relatedMedicalRecordId)
            .update({'isPaid': true});
      }

      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Gagal mencatat pembayaran: $e');
      return false;
    }
  }

  Future<bool> refundTransaction(TransactionModel transaction) async {
    try {
      await _firestore.collection('transactions').doc(transaction.id).update({
        'isRefunded': true,
        'paymentStatus': PaymentStatus.lunas.firestoreValue,
      });

      for (var item in transaction.items) {
        if (!item.isMedical) {
          final invRef = _firestore.collection('inventory').doc(item.itemId);
          await _firestore.runTransaction((tx) async {
            final snapshot = await tx.get(invRef);
            if (snapshot.exists) {
              int currentStock = (snapshot.data()?['stock'] ?? 0).toInt();
              tx.update(invRef, {'stock': currentStock + item.qty});
            }
          });
        }
      }

      if (transaction.relatedMedicalRecordId != null) {
        await _firestore
            .collection('medical_records')
            .doc(transaction.relatedMedicalRecordId)
            .update({
          'isPaid': false,
          'linkedTransactionId': FieldValue.delete(),
        });
      }

      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Gagal melakukan refund: $e');
      return false;
    }
  }

  Future<void> _deductInventoryStock(List<CartItem> items) async {
    for (var item in items) {
      if (!item.isMedical) {
        final invRef = _firestore.collection('inventory').doc(item.itemId);
        await _firestore.runTransaction((transaction) async {
          final snapshot = await transaction.get(invRef);
          if (snapshot.exists) {
            int currentStock = (snapshot.data()?['stock'] ?? 0).toInt();
            if (currentStock > 0) {
              transaction.update(invRef, {'stock': currentStock - item.qty});
            }
          }
        });
      }
    }
  }
}
