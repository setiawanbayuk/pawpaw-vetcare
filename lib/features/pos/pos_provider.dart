import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/transaction_model.dart';
import '../../models/inventory_model.dart';
import '../../models/medical_record_model.dart';

class PosProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<CartItem> _cart = [];
  List<CartItem> get cart => _cart;

  String? _activeMedicalRecordId;
  String? get activeMedicalRecordId => _activeMedicalRecordId;

  // Menghitung total harga di keranjang secara otomatis
  double get totalAmount =>
      _cart.fold(0, (sum, item) => sum + (item.price * item.qty));

  // 1. Tambah Barang Petshop Biasa (Stok AKAN dipotong saat bayar)
  void addToCart(InventoryModel item) {
    int index = _cart.indexWhere((c) => c.itemId == item.id && !c.isMedical);
    if (index >= 0) {
      _cart[index].qty += 1;
    } else {
      _cart.add(
        CartItem(
          itemId: item.id!,
          name: item.name,
          qty: 1,
          price: item.sellingPrice,
          isMedical: false, // Tanda: Barang reguler, stok harus dipotong nanti
        ),
      );
    }
    notifyListeners();
  }

  // 2. Tarik Tagihan Rekam Medis (Stok TIDAK dipotong lagi)
  void addMedicalRecordToCart(
    MedicalRecordModel record,
    List<InventoryModel> inventoryItems,
  ) {
    if (_activeMedicalRecordId != null) {
      clearCart(); // Kosongkan keranjang jika sebelumnya ada tagihan lain yang menggantung
    }

    _activeMedicalRecordId = record.id;

    // Looping semua obat yang ada di dalam rekam medis tersebut
    for (var prescribedMed in record.prescribedMedicines) {
      // Cari data obat asli di gudang untuk mengambil harga jualnya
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
            qty: prescribedMed.qty,
            price: matchingItem.sellingPrice,
            isMedical:
                true, // Tanda: dari rekam medis, STOK JANGAN DIPOTONG LAGI
          ),
        );
      }
    }
    notifyListeners();
  }

  void removeFromCart(int index) {
    _cart.removeAt(index);
    if (_cart.isEmpty) {
      _activeMedicalRecordId = null;
    }
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    _activeMedicalRecordId = null;
    notifyListeners();
  }

  // 3. Proses Pembayaran (Checkout)
  Future<bool> checkout(String paymentMethod) async {
    if (_cart.isEmpty) return false;

    try {
      final newTransaction = TransactionModel(
        date: DateTime.now(),
        items: _cart,
        totalAmount: totalAmount,
        paymentMethod: paymentMethod,
        relatedMedicalRecordId: _activeMedicalRecordId,
      );

      // A. Simpan data struk transaksi ke database
      await _firestore.collection('transactions').add(newTransaction.toMap());

      // B. Potong Stok Gudang (HANYA UNTUK BARANG YANG BUKAN DARI REKAM MEDIS)
      for (var item in _cart) {
        if (!item.isMedical) {
          final invRef = _firestore.collection('inventory').doc(item.itemId);
          await _firestore.runTransaction((transaction) async {
            final snapshot = await transaction.get(invRef);
            if (snapshot.exists) {
              int currentStock = (snapshot.data()?['stock'] ?? 0).toInt();
              // Pastikan kategori "Jasa" tidak dipotong stoknya jika Anda menyetel stoknya 0/infinity
              if (currentStock > 0) {
                transaction.update(invRef, {'stock': currentStock - item.qty});
              }
            }
          });
        }
      }

      // C. Tandai Rekam Medis menjadi "LUNAS"
      if (_activeMedicalRecordId != null) {
        await _firestore
            .collection('medical_records')
            .doc(_activeMedicalRecordId)
            .update({'isPaid': true});
      }

      clearCart();
      return true;
    } catch (e) {
      debugPrint('Gagal checkout: $e');
      return false;
    }
  }

  // 4. Proses Refund (Pembatalan Transaksi Kasir)
  Future<bool> refundTransaction(TransactionModel transaction) async {
    try {
      // A. Tandai transaksi menjadi Refunded di database
      await _firestore.collection('transactions').doc(transaction.id).update({
        'isRefunded': true,
      });

      // B. Kembalikan stok barang ke gudang (HANYA barang non-medis/retail)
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

      // C. Buka gembok Rekam Medis (Ubah isPaid menjadi false kembali)
      if (transaction.relatedMedicalRecordId != null) {
        await _firestore
            .collection('medical_records')
            .doc(transaction.relatedMedicalRecordId)
            .update({'isPaid': false});
      }

      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Gagal melakukan refund: $e');
      return false;
    }
  }
}
