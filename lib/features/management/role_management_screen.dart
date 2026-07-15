import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/glass_widgets.dart';
import '../../core/theme.dart';
import '../../models/app_menu.dart';
import '../../models/menu_permissions.dart';
import '../../models/user_model.dart';
import 'menu_permission_provider.dart';

class RoleManagementScreen extends StatefulWidget {
  final bool embedInHub;

  const RoleManagementScreen({super.key, this.embedInHub = false});

  @override
  State<RoleManagementScreen> createState() => _RoleManagementScreenState();
}

class _RoleManagementScreenState extends State<RoleManagementScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<MenuPermissionProvider>(context, listen: false)
          .fetchPermissions();
    });
  }

  IconData _roleIcon(UserRole role) => switch (role) {
        UserRole.admin => Icons.storefront_outlined,
        UserRole.dokter => Icons.medical_services_outlined,
        UserRole.manajemen => Icons.admin_panel_settings_outlined,
      };

  IconData _menuIcon(AppMenuId menu) => switch (menu) {
        AppMenuId.dashboard => Icons.dashboard_outlined,
        AppMenuId.pasien => Icons.pets_outlined,
        AppMenuId.gudang => Icons.inventory_2_outlined,
        AppMenuId.kasir => Icons.point_of_sale_outlined,
      };

  Future<void> _savePermissions() async {
    final provider = Provider.of<MenuPermissionProvider>(context, listen: false);
    final success = await provider.savePermissions();
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Hak akses menu berhasil disimpan'
              : provider.errorMessage ?? 'Gagal menyimpan',
        ),
        backgroundColor: success ? Colors.green : Colors.red,
      ),
    );
  }

  Future<void> _confirmReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset ke Default?'),
        content: const Text(
          'Semua pengaturan hak akses akan dikembalikan ke nilai awal.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      Provider.of<MenuPermissionProvider>(context, listen: false).resetToDefaults();
    }
  }

  Widget _buildBody() {
    return Consumer<MenuPermissionProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading && !provider.hasLoaded) {
          return const Center(child: CircularProgressIndicator());
        }

        final configurableRoles = UserRole.values
            .where((role) => role != UserRole.manajemen)
            .toList();

        return Stack(
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: AppTheme.backgroundGradient,
              ),
            ),
            RefreshIndicator(
              onRefresh: () => provider.fetchPermissions(force: true),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                children: [
                  if (!widget.embedInHub) ...[
                    const Text(
                      'Manajemen Hak Akses',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Atur menu yang dapat diakses setiap role',
                      style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                    ),
                    const SizedBox(height: 20),
                  ],
                  GlassCard(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: AppTheme.primaryColor.withValues(alpha: 0.9),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Role Manajemen selalu memiliki akses ke halaman ini. '
                            'Perubahan berlaku setelah pengguna login ulang atau refresh.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  ...configurableRoles.map((role) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: GlassCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryColor
                                        .withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    _roleIcon(role),
                                    color: AppTheme.primaryColor,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  role.label,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            ...AppMenuId.configurableMenus.map((menu) {
                              final enabled = provider.canAccess(role, menu);
                              return Column(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(16),
                                        onTap: () => provider.setPermission(
                                          role,
                                          menu,
                                          !enabled,
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color: enabled
                                                ? AppTheme.primaryColor
                                                    .withValues(alpha: 0.08)
                                                : Colors.white
                                                    .withValues(alpha: 0.03),
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            border: Border.all(
                                              color: enabled
                                                  ? AppTheme.primaryColor
                                                      .withValues(alpha: 0.25)
                                                  : Colors.white
                                                      .withValues(alpha: 0.06),
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(
                                                _menuIcon(menu),
                                                size: 20,
                                                color: enabled
                                                    ? AppTheme.primaryColor
                                                    : AppTheme.textMuted,
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      menu.label,
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                    Text(
                                                      menu.description,
                                                      style: const TextStyle(
                                                        fontSize: 11,
                                                        color:
                                                            AppTheme.textMuted,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Switch(
                                                value: enabled,
                                                activeThumbColor:
                                                    AppTheme.primaryColor,
                                                onChanged: (value) =>
                                                    provider.setPermission(
                                                  role,
                                                  menu,
                                                  value,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (menu == AppMenuId.pasien && enabled)
                                    ...PasienSubFeature.configurableFeatures
                                        .map((feature) {
                                      final subEnabled = provider
                                          .canAccessPasienSub(role, feature);
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          left: 20,
                                          bottom: 8,
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: subEnabled
                                                ? Colors.white
                                                    .withValues(alpha: 0.04)
                                                : Colors.white
                                                    .withValues(alpha: 0.02),
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            border: Border.all(
                                              color: Colors.white
                                                  .withValues(alpha: 0.06),
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      feature.label,
                                                      style: const TextStyle(
                                                        fontSize: 13,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                    Text(
                                                      feature.description,
                                                      style: const TextStyle(
                                                        fontSize: 11,
                                                        color:
                                                            AppTheme.textMuted,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Switch(
                                                value: subEnabled,
                                                activeThumbColor:
                                                    AppTheme.primaryColor,
                                                onChanged: (value) => provider
                                                    .setPasienSubPermission(
                                                  role,
                                                  feature,
                                                  value,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    }),
                                ],
                              );
                            }),
                          ],
                        ),
                      ),
                    );
                  }),
                  GlassCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _roleIcon(UserRole.manajemen),
                              color: AppTheme.primaryColor,
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'Manajemen',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Role ini mengatur hak akses dan selalu dapat membuka '
                          'halaman Manajemen. Menu operasional di bawah dapat disesuaikan.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...AppMenuId.configurableMenus.map((menu) {
                          final enabled =
                              provider.canAccess(UserRole.manajemen, menu);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                Icon(
                                  _menuIcon(menu),
                                  size: 18,
                                  color: AppTheme.textMuted,
                                ),
                                const SizedBox(width: 10),
                                Expanded(child: Text(menu.label)),
                                Switch(
                                  value: enabled,
                                  activeThumbColor: AppTheme.primaryColor,
                                  onChanged: (value) => provider.setPermission(
                                    UserRole.manajemen,
                                    menu,
                                    value,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: provider.isSaving ? null : _confirmReset,
                      icon: const Icon(Icons.restart_alt),
                      label: const Text('Reset'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: provider.isSaving ? null : _savePermissions,
                      icon: provider.isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(provider.isSaving ? 'Menyimpan...' : 'Simpan'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.embedInHub) return _buildBody();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: _buildBody(),
    );
  }
}
