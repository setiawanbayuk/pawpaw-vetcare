import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/inventory_model.dart';
import '../../core/document_id_service.dart';

class InventoryProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<InventoryModel> _items = [];
  List<InventoryModel> get items => _items;

  List<InventoryModel>? _medicinesCache;
  List<InventoryModel> get medicines {
    _medicinesCache ??= _items.where((item) => item.category == 'Obat').toList();
    return _medicinesCache!;
  }

  bool _isLoading = false;
  bool _hasLoaded = false;

  bool get isLoading => _isLoading;

  void _invalidateMedicinesCache() => _medicinesCache = null;

  Future<void> fetchItems({bool force = false}) async {
    if (_isLoading) return;
    if (_hasLoaded && !force) return;

    _isLoading = true;
    notifyListeners();

    try {
      final snapshot =
          await _firestore.collection('inventory').orderBy('name').get();
      _items = snapshot.docs
          .map((doc) => InventoryModel.fromMap(doc.data(), doc.id))
          .toList();
      _invalidateMedicinesCache();
      _hasLoaded = true;
    } catch (e) {
      debugPrint("Gagal mengambil data inventaris: $e");
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> addItem(InventoryModel item) async {
    try {
      final id = await DocumentIdService.instance
          .generate(InventoryModel.collection);
      await _firestore
          .collection(InventoryModel.collection)
          .doc(id)
          .set(item.toMap());
      _items.add(InventoryModel(
        id: id,
        name: item.name,
        alias: item.alias,
        category: item.category,
        unit: item.unit,
        stock: item.stock,
        purchasePrice: item.purchasePrice,
        sellingPrice: item.sellingPrice,
      ));
      _items.sort((a, b) => a.name.compareTo(b.name));
      _invalidateMedicinesCache();
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint("Gagal menambah barang: $e");
      return false;
    }
  }

  Future<bool> updateItem(InventoryModel item) async {
    try {
      await _firestore.collection('inventory').doc(item.id).update(item.toMap());
      final index = _items.indexWhere((i) => i.id == item.id);
      if (index >= 0) {
        _items[index] = item;
        _items.sort((a, b) => a.name.compareTo(b.name));
        _invalidateMedicinesCache();
        notifyListeners();
      }
      return true;
    } catch (e) {
      debugPrint("Gagal update barang: $e");
      return false;
    }
  }

  Future<bool> deleteItem(String itemId) async {
    try {
      await _firestore.collection('inventory').doc(itemId).delete();
      _items.removeWhere((i) => i.id == itemId);
      _invalidateMedicinesCache();
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint("Gagal menghapus barang: $e");
      return false;
    }
  }
}
