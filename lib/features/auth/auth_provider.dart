import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/password_helper.dart';
import '../../core/document_id_service.dart';
import '../../models/user_model.dart';

class AuthProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  UserModel? _currentUser;
  bool _isLoading = true;
  String? _errorMessage;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _currentUser != null;
  String? get errorMessage => _errorMessage;
  UserRole? get role => _currentUser?.role;

  static const _sessionUserIdKey = 'session_user_id';

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _ensureDefaultUsers();
      await _restoreSession();
    } catch (e) {
      debugPrint('Gagal inisialisasi auth: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> login(String username, String password) async {
    _errorMessage = null;
    _isLoading = true;
    notifyListeners();

    try {
      final normalizedUsername = username.trim().toLowerCase();
      final snapshot = await _firestore
          .collection('users')
          .where('username', isEqualTo: normalizedUsername)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) {
        _errorMessage = 'Username atau password salah';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final doc = snapshot.docs.first;
      final data = doc.data();
      final salt = data['passwordSalt'] as String? ?? '';
      final hash = data['passwordHash'] as String? ?? '';

      if (!PasswordHelper.verifyPassword(password, salt, hash)) {
        _errorMessage = 'Username atau password salah';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      _currentUser = UserModel.fromMap(data, doc.id);
      await _saveSession(_currentUser!.id);
    } catch (e) {
      debugPrint('Login gagal: $e');
      _errorMessage = 'Terjadi kesalahan saat login';
    }

    _isLoading = false;
    notifyListeners();
    return _currentUser != null;
  }

  Future<void> logout() async {
    _currentUser = null;
    _errorMessage = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionUserIdKey);
    notifyListeners();
  }

  Future<void> _restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString(_sessionUserIdKey);
    if (userId == null || userId.isEmpty) return;

    final doc = await _firestore.collection('users').doc(userId).get();
    if (!doc.exists) {
      await prefs.remove(_sessionUserIdKey);
      return;
    }

    _currentUser = UserModel.fromMap(doc.data()!, doc.id);
  }

  Future<void> _saveSession(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionUserIdKey, userId);
  }

  Future<void> _ensureDefaultUsers() async {
    final snapshot = await _firestore.collection('users').limit(1).get();
    if (snapshot.docs.isNotEmpty) return;

    await _createUser(
      username: 'admin',
      password: 'admin123',
      displayName: 'Admin Toko',
      role: UserRole.admin,
    );
    await _createUser(
      username: 'dokter',
      password: 'dokter123',
      displayName: 'Dokter',
      role: UserRole.dokter,
    );
  }

  Future<void> _createUser({
    required String username,
    required String password,
    required String displayName,
    required UserRole role,
  }) async {
    final salt = PasswordHelper.generateSalt();
    final passwordHash = PasswordHelper.hashPassword(password, salt);
    final id =
        await DocumentIdService.instance.generate(UserModel.collection);

    await _firestore.collection(UserModel.collection).doc(id).set({
      'username': username.toLowerCase(),
      'displayName': displayName,
      'role': role.firestoreValue,
      'passwordSalt': salt,
      'passwordHash': passwordHash,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
