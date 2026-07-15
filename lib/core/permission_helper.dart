import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../features/auth/auth_provider.dart';
import '../features/management/menu_permission_provider.dart';
import '../models/app_menu.dart';
import '../models/user_model.dart';

extension PermissionContext on BuildContext {
  MenuPermissionProvider get _permissions =>
      Provider.of<MenuPermissionProvider>(this, listen: false);

  UserRole? get _role => Provider.of<AuthProvider>(this, listen: false).role;

  bool get canUsePasienFeatures {
    final role = _role;
    if (role == null) return false;
    return _permissions.canAccessPasienHub(role);
  }

  bool get canRegisterPatients {
    final role = _role;
    if (role == null) return false;
    return _permissions.canRegisterPatients(role);
  }

  bool get canManageMedicalRecords {
    final role = _role;
    if (role == null) return false;
    return _permissions.canManageMedicalRecords(role);
  }

  bool get canManageReminders {
    final role = _role;
    if (role == null) return false;
    return _permissions.canManageReminders(role);
  }

  bool get canUseKasirFeatures {
    final role = _role;
    if (role == null) return false;
    return _permissions.canAccess(role, AppMenuId.kasir);
  }
}
