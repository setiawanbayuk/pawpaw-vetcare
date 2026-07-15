import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/app_menu.dart';
import '../../models/menu_permissions.dart';
import '../../models/user_model.dart';

class MenuPermissionProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Map<UserRole, Map<AppMenuId, bool>> _permissions =
      MenuPermissions.defaults;
  Map<UserRole, Map<PasienSubFeature, bool>> _pasienSubPermissions =
      MenuPermissions.defaultPasienSub;
  Map<UserRole, bool> _roleHasExplicitPasienSubKeys = {};
  bool _isLoading = false;
  bool _isSaving = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;

  Map<UserRole, Map<AppMenuId, bool>> get permissions => _permissions;
  Map<UserRole, Map<PasienSubFeature, bool>> get pasienSubPermissions =>
      _pasienSubPermissions;

  Future<void> fetchPermissions({
    bool force = false,
    UserRole? seedAsRole,
  }) async {
    if (_isLoading) return;
    if (_hasLoaded && !force) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final doc = await _firestore.doc(MenuPermissions.firestoreDocPath).get();
      if (!doc.exists) {
        if (seedAsRole == UserRole.manajemen) {
          await _firestore.doc(MenuPermissions.firestoreDocPath).set(
                MenuPermissions.toFirestore(
                  MenuPermissions.defaults,
                  MenuPermissions.defaultPasienSub,
                ),
              );
        }
        _permissions = MenuPermissions.fromFirestore(null);
        _pasienSubPermissions = MenuPermissions.pasienSubFromFirestore(null);
        _roleHasExplicitPasienSubKeys = {
          for (final role in UserRole.values) role: false,
        };
      } else {
        final data = doc.data();
        _permissions = MenuPermissions.fromFirestore(data);
        _pasienSubPermissions = MenuPermissions.pasienSubFromFirestore(data);
        _roleHasExplicitPasienSubKeys = {
          for (final role in UserRole.values)
            role: MenuPermissions.hasExplicitPasienSubKeys(data, role),
        };
      }
      _hasLoaded = true;
    } catch (e) {
      debugPrint('Gagal memuat hak akses menu: $e');
      _errorMessage = 'Gagal memuat pengaturan hak akses';
      _permissions = MenuPermissions.defaults;
      _pasienSubPermissions = MenuPermissions.defaultPasienSub;
      _roleHasExplicitPasienSubKeys = {
        for (final role in UserRole.values) role: false,
      };
    }

    _isLoading = false;
    notifyListeners();
  }

  bool canAccess(UserRole role, AppMenuId menu) {
    return _permissions[role]?[menu] ?? MenuPermissions.defaults[role]![menu]!;
  }

  bool _usesLegacyPasienAccess(UserRole role) {
    return !(_roleHasExplicitPasienSubKeys[role] ?? false);
  }

  bool canAccessPasienSub(UserRole role, PasienSubFeature feature) {
    if (_usesLegacyPasienAccess(role)) {
      if (role == UserRole.admin && canAccess(role, AppMenuId.pasien)) {
        return MenuPermissions.defaultPasienSub[role]![feature]!;
      }
      return canAccess(role, AppMenuId.pasien);
    }
    return _pasienSubPermissions[role]?[feature] ??
        MenuPermissions.defaultPasienSub[role]![feature]!;
  }

  bool canAccessPasienHub(UserRole role) {
    if (!canAccess(role, AppMenuId.pasien)) return false;
    if (_usesLegacyPasienAccess(role)) return true;
    return PasienSubFeature.values.any(
      (feature) => canAccessPasienSub(role, feature),
    );
  }

  bool canAccessPasienFeatures(UserRole role) => canAccessPasienHub(role);

  bool canRegisterPatients(UserRole role) =>
      canAccessPasienSub(role, PasienSubFeature.daftar);

  bool canManageMedicalRecords(UserRole role) =>
      canAccessPasienSub(role, PasienSubFeature.rekamMedis);

  bool canManageReminders(UserRole role) =>
      canAccessPasienSub(role, PasienSubFeature.pengingat);

  void setPermission(UserRole role, AppMenuId menu, bool enabled) {
    _permissions.putIfAbsent(role, () => Map.from(MenuPermissions.defaults[role]!));
    _permissions[role]![menu] = enabled;
    notifyListeners();
  }

  void setPasienSubPermission(
    UserRole role,
    PasienSubFeature feature,
    bool enabled,
  ) {
    _pasienSubPermissions.putIfAbsent(
      role,
      () => Map.from(MenuPermissions.defaultPasienSub[role]!),
    );
    _pasienSubPermissions[role]![feature] = enabled;
    _roleHasExplicitPasienSubKeys[role] = true;
    notifyListeners();
  }

  Future<bool> savePermissions() async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _firestore.doc(MenuPermissions.firestoreDocPath).set(
            MenuPermissions.toFirestore(_permissions, _pasienSubPermissions),
          );
      _roleHasExplicitPasienSubKeys = {
        for (final role in UserRole.values) role: true,
      };
      _isSaving = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Gagal menyimpan hak akses menu: $e');
      _errorMessage = 'Gagal menyimpan pengaturan';
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  void resetToDefaults() {
    _permissions = MenuPermissions.fromFirestore(null);
    _pasienSubPermissions = MenuPermissions.pasienSubFromFirestore(null);
    _roleHasExplicitPasienSubKeys = {
      for (final role in UserRole.values) role: false,
    };
    notifyListeners();
  }
}
