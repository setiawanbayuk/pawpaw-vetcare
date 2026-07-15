import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/auth_email.dart';
import '../../core/firebase_auth_service.dart';
import '../../models/user_model.dart';

class UserManagementProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<UserModel> _users = [];
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  List<UserModel> get users => _users;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;

  Future<void> fetchUsers({bool force = false}) async {
    if (_isLoading) return;
    if (_hasLoaded && !force) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final snapshot = await _firestore.collection(UserModel.collection).get();
      _users = snapshot.docs
          .map((doc) => UserModel.fromMap(doc.data(), doc.id))
          .toList()
        ..sort((a, b) => a.displayName.compareTo(b.displayName));
      _hasLoaded = true;
    } catch (e) {
      debugPrint('Gagal memuat pengguna: $e');
      _errorMessage = 'Gagal memuat daftar pengguna';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> isUsernameTaken(String username, {String? excludeUserId}) async {
    final normalized = username.trim().toLowerCase();
    final snapshot = await _firestore
        .collection(UserModel.collection)
        .where('username', isEqualTo: normalized)
        .limit(1)
        .get();
    if (snapshot.docs.isEmpty) return false;
    if (excludeUserId != null && snapshot.docs.first.id == excludeUserId) {
      return false;
    }
    return true;
  }

  Future<bool> createUser({
    required String username,
    required String password,
    required String displayName,
    required UserRole role,
  }) async {
    try {
      final normalized = username.trim().toLowerCase();
      if (normalized.isEmpty || password.length < 6) return false;
      if (await isUsernameTaken(normalized)) {
        _errorMessage = 'Username sudah digunakan';
        notifyListeners();
        return false;
      }

      final email = AuthEmail.fromUsername(normalized);
      final credential = await FirebaseAuthService.createUser(
        email: email,
        password: password,
      );
      final uid = credential.user!.uid;

      await _firestore.collection(UserModel.collection).doc(uid).set({
        'username': normalized,
        'displayName': displayName.trim(),
        'role': role.firestoreValue,
        'createdAt': FieldValue.serverTimestamp(),
      });

      _users.add(UserModel(
        id: uid,
        username: normalized,
        displayName: displayName.trim(),
        role: role,
      ));
      _users.sort((a, b) => a.displayName.compareTo(b.displayName));
      _errorMessage = null;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      debugPrint('Gagal membuat pengguna auth: ${e.code}');
      _errorMessage = e.message ?? 'Gagal membuat akun login';
      notifyListeners();
      return false;
    } catch (e) {
      debugPrint('Gagal membuat pengguna: $e');
      _errorMessage = 'Gagal membuat pengguna';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateUser({
    required String userId,
    required String displayName,
    required UserRole role,
  }) async {
    try {
      await _firestore.collection(UserModel.collection).doc(userId).update({
        'displayName': displayName.trim(),
        'role': role.firestoreValue,
      });

      final index = _users.indexWhere((user) => user.id == userId);
      if (index >= 0) {
        _users[index] = UserModel(
          id: userId,
          username: _users[index].username,
          displayName: displayName.trim(),
          role: role,
        );
        _users.sort((a, b) => a.displayName.compareTo(b.displayName));
      }

      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Gagal memperbarui pengguna: $e');
      _errorMessage = 'Gagal memperbarui pengguna';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteUser(String userId, {required String currentUserId}) async {
    if (userId == currentUserId) {
      _errorMessage = 'Tidak dapat menghapus akun yang sedang login';
      notifyListeners();
      return false;
    }

    try {
      await _firestore.collection(UserModel.collection).doc(userId).delete();
      _users.removeWhere((user) => user.id == userId);
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Gagal menghapus pengguna: $e');
      _errorMessage = 'Gagal menghapus pengguna';
      notifyListeners();
      return false;
    }
  }
}
