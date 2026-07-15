import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/auth_email.dart';
import '../../core/firebase_auth_service.dart';
import '../../models/user_model.dart';

class AuthProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  UserModel? _currentUser;
  bool _isLoading = true;
  String? _errorMessage;

  static const _defaultAccounts = {
    'manajemen': ('Manajemen', UserRole.manajemen),
    'admin': ('Admin Toko', UserRole.admin),
    'dokter': ('Dokter', UserRole.dokter),
  };

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _currentUser != null && _auth.currentUser != null;
  String? get errorMessage => _errorMessage;
  UserRole? get role => _currentUser?.role;

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Pulihkan sesi tersimpan dulu — jangan hapus dengan bootstrap.
      await _restoreSession();
      if (!isLoggedIn) {
        await _bootstrapDefaultAccounts();
      }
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
      final email = AuthEmail.fromUsername(normalizedUsername);

      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final uid = credential.user!.uid;
      final profile = await _loadOrMigrateProfile(
        uid: uid,
        username: normalizedUsername,
      );

      if (profile == null) {
        await _auth.signOut();
        _errorMessage = 'Profil pengguna tidak ditemukan';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      _currentUser = profile;
    } on FirebaseAuthException catch (e) {
      debugPrint('Login gagal: ${e.code}');
      _errorMessage = switch (e.code) {
        'operation-not-allowed' =>
          'Login Email/Password belum diaktifkan di Firebase Console',
        'invalid-credential' || 'invalid-login-credentials' || 'user-not-found' ||
        'wrong-password' =>
          'Username atau password salah',
        _ => 'Terjadi kesalahan saat login',
      };
    } on FirebaseException catch (e) {
      debugPrint('Login gagal Firestore: ${e.code}');
      _errorMessage = e.code == 'permission-denied'
          ? 'Akses profil ditolak. Coba lagi atau hubungi manajemen.'
          : 'Terjadi kesalahan saat memuat profil';
      await _auth.signOut();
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
    await _auth.signOut();
    notifyListeners();
  }

  Future<void> _restoreSession() async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) return;

    final username = AuthEmail.usernameFromEmail(firebaseUser.email ?? '');
    final profile = await _loadOrMigrateProfile(
      uid: firebaseUser.uid,
      username: username,
    );
    if (profile == null) {
      await _auth.signOut();
      return;
    }

    _currentUser = profile;
  }

  Future<void> _bootstrapDefaultAccounts() async {
    const defaults = [
      (username: 'manajemen', password: 'manajemen123', displayName: 'Manajemen', role: UserRole.manajemen),
      (username: 'admin', password: 'admin123', displayName: 'Admin Toko', role: UserRole.admin),
      (username: 'dokter', password: 'dokter123', displayName: 'Dokter', role: UserRole.dokter),
    ];

    for (final account in defaults) {
      try {
        await _ensureAccountProfile(
          username: account.username,
          password: account.password,
          displayName: account.displayName,
          role: account.role,
          asManajemen: account.role == UserRole.manajemen,
        );
      } catch (e) {
        debugPrint('Bootstrap ${account.username} gagal: $e');
      }
    }
  }

  Future<void> _ensureAccountProfile({
    required String username,
    required String password,
    required String displayName,
    required UserRole role,
    required bool asManajemen,
  }) async {
    final email = AuthEmail.fromUsername(username);
    final uid = await FirebaseAuthService.ensureAuthAccountExists(
      email: email,
      password: password,
    );

    final ref = _firestore.collection(UserModel.collection).doc(uid);
    final profileData = {
      'username': username,
      'displayName': displayName,
      'role': role.firestoreValue,
      'createdAt': FieldValue.serverTimestamp(),
    };

    if (asManajemen) {
      await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      try {
        await _createProfileIfMissing(
          ref: ref,
          uid: uid,
          username: username,
          profileData: profileData,
        );
      } finally {
        await _auth.signOut();
      }
      return;
    }

    final manajemenEmail = AuthEmail.fromUsername('manajemen');
    try {
      await _auth.signInWithEmailAndPassword(
        email: manajemenEmail,
        password: 'manajemen123',
      );
      await _createProfileIfMissing(
        ref: ref,
        uid: uid,
        username: username,
        profileData: profileData,
      );
    } on FirebaseAuthException catch (e) {
      debugPrint('Bootstrap $username tanpa manajemen: ${e.code}');
      await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      try {
        await _createProfileIfMissing(
          ref: ref,
          uid: uid,
          username: username,
          profileData: profileData,
          skipLegacyMigration: true,
        );
      } finally {
        await _auth.signOut();
      }
      return;
    } finally {
      await _auth.signOut();
    }
  }

  Future<void> _createProfileIfMissing({
    required DocumentReference<Map<String, dynamic>> ref,
    required String uid,
    required String username,
    required Map<String, dynamic> profileData,
    bool skipLegacyMigration = false,
  }) async {
    if (!skipLegacyMigration) {
      final migrated = await _migrateLegacyProfileIfNeeded(
        ref: ref,
        uid: uid,
        username: username,
        profileData: profileData,
      );
      if (migrated) return;
    }

    final existing = await ref.get();
    if (existing.exists) return;
    await ref.set(profileData);
  }

  Future<bool> _migrateLegacyProfileIfNeeded({
    required DocumentReference<Map<String, dynamic>> ref,
    required String uid,
    required String username,
    required Map<String, dynamic> profileData,
  }) async {
    final existing = await ref.get();
    if (existing.exists) return true;

    try {
      final legacy = await _firestore
          .collection(UserModel.collection)
          .where('username', isEqualTo: username)
          .limit(1)
          .get();

      if (legacy.docs.isEmpty) return false;

      final legacyDoc = legacy.docs.first;
      if (legacyDoc.id == uid) return false;

      final data = legacyDoc.data();
      await ref.set({
        'username': data['username'] ?? username,
        'displayName': data['displayName'] ?? profileData['displayName'],
        'role': data['role'] ?? profileData['role'],
        'createdAt': data['createdAt'] ?? FieldValue.serverTimestamp(),
      });
      debugPrint('Migrasi profil $username dari ${legacyDoc.id} ke $uid');
      return true;
    } on FirebaseException catch (e) {
      debugPrint('Migrasi profil $username dilewati: ${e.code}');
      return false;
    }
  }

  Future<UserModel?> _loadOrMigrateProfile({
    required String uid,
    required String username,
  }) async {
    final normalizedUsername = username.trim().toLowerCase();
    final userRef = _firestore.collection(UserModel.collection).doc(uid);

    try {
      final userDoc = await userRef.get();
      if (userDoc.exists) {
        return UserModel.fromMap(userDoc.data()!, uid);
      }

      final defaultAccount = _defaultAccounts[normalizedUsername];
      if (defaultAccount != null) {
        final data = {
          'username': normalizedUsername,
          'displayName': defaultAccount.$1,
          'role': defaultAccount.$2.firestoreValue,
          'createdAt': FieldValue.serverTimestamp(),
        };
        await userRef.set(data);
        debugPrint('Profil default $normalizedUsername dibuat di $uid');
        return UserModel(
          id: uid,
          username: normalizedUsername,
          displayName: defaultAccount.$1,
          role: defaultAccount.$2,
        );
      }

      return null;
    } on FirebaseException catch (e) {
      debugPrint('Gagal memuat profil $normalizedUsername: ${e.code}');
      rethrow;
    }
  }
}
