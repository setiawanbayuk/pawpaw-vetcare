import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/inventory_model.dart';
import '../../core/document_id_service.dart';

class InventoryProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  List<InventoryModel> _items = [];
  List<InventoryModel> get items => _items;

  // Memisahkan list khusus obat agar mudah dipanggil di Form Rekam Medis
  List<InventoryModel> get medicines => _items.where((item) => item.category == 'Obat').toList();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // 1. Ambil semua data barang dari Firestore
  Future<void> fetchItems() async {
    _isLoading = true;
    notifyListeners();

    try {
      final snapshot = await _firestore.collection('inventory').orderBy('name').get();
      _items = snapshot.docs.map((doc) => InventoryModel.fromMap(doc.data(), doc.id)).toList();
    } catch (e) {
      debugPrint("Gagal mengambil data inventaris: $e");
    }

    _isLoading = false;
    notifyListeners();
  }

  // 2. Tambah Barang Baru
  Future<bool> addItem(InventoryModel item) async {
    try {
      final id = await DocumentIdService.instance
          .generate(InventoryModel.collection);
      await _firestore
          .collection(InventoryModel.collection)
          .doc(id)
          .set(item.toMap());
      await fetchItems(); // Refresh data
      return true;
    } catch (e) {
      debugPrint("Gagal menambah barang: $e");
      return false;
    }
  }

  // 3. Update Barang (Edit data / Update Stok Manual)
  Future<bool> updateItem(InventoryModel item) async {
    try {
      await _firestore.collection('inventory').doc(item.id).update(item.toMap());
      await fetchItems();
      return true;
    } catch (e) {
      debugPrint("Gagal update barang: $e");
      return false;
    }
  }

  // 4. Hapus Barang
  Future<bool> deleteItem(String itemId) async {
    try {
      await _firestore.collection('inventory').doc(itemId).delete();
      await fetchItems();
      return true;
    } catch (e) {
      debugPrint("Gagal menghapus barang: $e");
      return false;
    }
  }
}