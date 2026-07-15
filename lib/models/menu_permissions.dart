import 'app_menu.dart';
import 'user_model.dart';

enum PasienSubFeature {
  daftar,
  rekamMedis,
  pengingat;

  String get label => switch (this) {
        PasienSubFeature.daftar => 'Daftar Pasien',
        PasienSubFeature.rekamMedis => 'Rekam Medis / Diagnosa',
        PasienSubFeature.pengingat => 'Pengingat Kontrol',
      };

  String get description => switch (this) {
        PasienSubFeature.daftar => 'Tambah & kelola data pemilik dan hewan',
        PasienSubFeature.rekamMedis =>
          'Tambah, edit, dan batalkan rekam medis',
        PasienSubFeature.pengingat => 'Kelola pengingat jadwal kontrol',
      };

  String get firestoreKey => switch (this) {
        PasienSubFeature.daftar => 'pasien_daftar',
        PasienSubFeature.rekamMedis => 'pasien_rekam_medis',
        PasienSubFeature.pengingat => 'pasien_pengingat',
      };

  static PasienSubFeature? fromFirestoreKey(String key) {
    for (final feature in PasienSubFeature.values) {
      if (feature.firestoreKey == key) return feature;
    }
    return null;
  }

  static const configurableFeatures = PasienSubFeature.values;
}

class MenuPermissions {
  static const firestoreDocPath = 'app_config/menu_permissions';

  static Map<UserRole, Map<AppMenuId, bool>> get defaults => {
        UserRole.admin: {
          AppMenuId.dashboard: true,
          AppMenuId.pasien: true,
          AppMenuId.gudang: true,
          AppMenuId.kasir: true,
        },
        UserRole.dokter: {
          AppMenuId.dashboard: true,
          AppMenuId.pasien: true,
          AppMenuId.gudang: true,
          AppMenuId.kasir: true,
        },
        UserRole.manajemen: {
          AppMenuId.dashboard: true,
          AppMenuId.pasien: true,
          AppMenuId.gudang: true,
          AppMenuId.kasir: true,
        },
      };

  static Map<UserRole, Map<PasienSubFeature, bool>> get defaultPasienSub => {
        UserRole.admin: {
          PasienSubFeature.daftar: true,
          PasienSubFeature.rekamMedis: false,
          PasienSubFeature.pengingat: false,
        },
        UserRole.dokter: {
          PasienSubFeature.daftar: true,
          PasienSubFeature.rekamMedis: true,
          PasienSubFeature.pengingat: true,
        },
        UserRole.manajemen: {
          PasienSubFeature.daftar: true,
          PasienSubFeature.rekamMedis: true,
          PasienSubFeature.pengingat: true,
        },
      };

  static Map<UserRole, Map<AppMenuId, bool>> fromFirestore(
    Map<String, dynamic>? data,
  ) {
    final result = <UserRole, Map<AppMenuId, bool>>{};
    for (final role in UserRole.values) {
      result[role] = Map<AppMenuId, bool>.from(defaults[role]!);
    }
    if (data == null) return result;

    for (final role in UserRole.values) {
      final roleData = data[role.firestoreValue];
      if (roleData is! Map) continue;
      for (final menu in AppMenuId.values) {
        final value = roleData[menu.firestoreKey];
        if (value is bool) {
          result[role]![menu] = value;
        }
      }
    }
    return result;
  }

  static Map<UserRole, Map<PasienSubFeature, bool>> pasienSubFromFirestore(
    Map<String, dynamic>? data,
  ) {
    final result = <UserRole, Map<PasienSubFeature, bool>>{};
    for (final role in UserRole.values) {
      result[role] = Map<PasienSubFeature, bool>.from(defaultPasienSub[role]!);
    }
    if (data == null) return result;

    for (final role in UserRole.values) {
      final roleData = data[role.firestoreValue];
      if (roleData is! Map) continue;
      for (final feature in PasienSubFeature.values) {
        final value = roleData[feature.firestoreKey];
        if (value is bool) {
          result[role]![feature] = value;
        }
      }
    }
    return result;
  }

  static bool hasExplicitPasienSubKeys(Map<String, dynamic>? data, UserRole role) {
    final roleData = data?[role.firestoreValue];
    if (roleData is! Map) return false;
    return PasienSubFeature.values.any(
      (feature) => roleData.containsKey(feature.firestoreKey),
    );
  }

  static Map<String, dynamic> toFirestore(
    Map<UserRole, Map<AppMenuId, bool>> permissions,
    Map<UserRole, Map<PasienSubFeature, bool>> pasienSubPermissions,
  ) {
    return {
      for (final role in UserRole.values)
        role.firestoreValue: {
          for (final menu in AppMenuId.values)
            menu.firestoreKey: permissions[role]![menu] ?? false,
          for (final feature in PasienSubFeature.values)
            feature.firestoreKey: pasienSubPermissions[role]![feature] ?? false,
        },
    };
  }
}
