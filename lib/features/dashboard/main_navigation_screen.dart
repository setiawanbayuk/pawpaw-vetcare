import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/app_menu.dart';
import '../../models/user_model.dart';
import '../auth/auth_provider.dart';
import '../inventory/inventory_list_screen.dart';
import '../inventory/inventory_provider.dart';
import '../management/menu_permission_provider.dart';
import '../management/management_hub_screen.dart';
import '../patients/patient_hub_screen.dart';
import '../patients/pet_provider.dart';
import '../pos/pos_hub_screen.dart';
import '../management/user_management_provider.dart';
import '../reminders/reminder_provider.dart';
import 'dashboard_provider.dart';
import 'dashboard_screen.dart';

class _NavItem {
  final AppMenuId menuId;
  final Widget screen;
  final NavigationDestination destination;

  const _NavItem({
    required this.menuId,
    required this.screen,
    required this.destination,
  });
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  static _MainNavigationScreenState? of(BuildContext context) {
    return context.findAncestorStateOfType<_MainNavigationScreenState>();
  }

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 0;

  static const _standardNavItems = [
    _NavItem(
      menuId: AppMenuId.dashboard,
      screen: DashboardScreen(),
      destination: NavigationDestination(
        icon: Icon(Icons.dashboard_outlined),
        selectedIcon: Icon(Icons.dashboard),
        label: 'Dashboard',
        tooltip: 'Dashboard',
      ),
    ),
    _NavItem(
      menuId: AppMenuId.pasien,
      screen: PatientHubScreen(),
      destination: NavigationDestination(
        icon: Icon(Icons.pets_outlined),
        selectedIcon: Icon(Icons.pets),
        label: 'Pasien',
        tooltip: 'Pasien & Pengingat',
      ),
    ),
    _NavItem(
      menuId: AppMenuId.gudang,
      screen: InventoryListScreen(),
      destination: NavigationDestination(
        icon: Icon(Icons.inventory_2_outlined),
        selectedIcon: Icon(Icons.inventory_2),
        label: 'Gudang',
        tooltip: 'Inventori',
      ),
    ),
    _NavItem(
      menuId: AppMenuId.kasir,
      screen: PosHubScreen(),
      destination: NavigationDestination(
        icon: Icon(Icons.point_of_sale_outlined),
        selectedIcon: Icon(Icons.point_of_sale),
        label: 'Kasir',
        tooltip: 'Kasir & Riwayat',
      ),
    ),
  ];

  static const _manajemenNavItem = _NavItem(
    menuId: AppMenuId.dashboard,
    screen: ManagementHubScreen(),
    destination: NavigationDestination(
      icon: Icon(Icons.admin_panel_settings_outlined),
      selectedIcon: Icon(Icons.admin_panel_settings),
      label: 'Manajemen',
      tooltip: 'Hak Akses Menu',
    ),
  );

  List<_NavItem> _visibleNavItems(
    UserRole role,
    MenuPermissionProvider permissions,
  ) {
    final items = _standardNavItems
        .where((item) {
          if (item.menuId == AppMenuId.pasien) {
            return permissions.canAccessPasienHub(role);
          }
          return permissions.canAccess(role, item.menuId);
        })
        .toList();
    if (role == UserRole.manajemen) {
      items.add(_manajemenNavItem);
    }
    return items;
  }

  void goToTab(String label) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final permissions =
        Provider.of<MenuPermissionProvider>(context, listen: false);
    final role = auth.role;
    if (role == null) return;
    final navItems = _visibleNavItems(role, permissions);
    final index = navItems.indexWhere((item) => item.destination.label == label);
    if (index >= 0) {
      setState(() => _selectedIndex = index);
    }
  }

  void goToPosPiutangTab() {
    goToTab('Kasir');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      PosHubScreen.switchToTab(2);
    });
  }

  void goToPatientHubTab(int tabIndex) {
    goToTab('Pasien');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      PatientHubScreen.switchToTab(tabIndex);
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  void _loadData() {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final permissions =
        Provider.of<MenuPermissionProvider>(context, listen: false);
    final role = auth.role;
    if (role == null) return;

    permissions.fetchPermissions(seedAsRole: role);
    Provider.of<ReminderProvider>(context, listen: false)
        .loadNotificationHistory();

    if (permissions.canAccess(role, AppMenuId.gudang)) {
      Provider.of<InventoryProvider>(context, listen: false).fetchItems();
    }

    if (permissions.canAccess(role, AppMenuId.kasir) ||
        permissions.canAccess(role, AppMenuId.dashboard)) {
      Provider.of<DashboardProvider>(context, listen: false).fetchTransactions();
    }

    if (role == UserRole.manajemen) {
      Provider.of<UserManagementProvider>(context, listen: false).fetchUsers();
    }

    if (permissions.canRegisterPatients(role) ||
        permissions.canManageMedicalRecords(role) ||
        permissions.canManageReminders(role)) {
      Provider.of<PetProvider>(context, listen: false).fetchData();
      if (permissions.canManageMedicalRecords(role)) {
        Provider.of<PetProvider>(context, listen: false).fetchTodaysCases();
      }
      if (permissions.canManageReminders(role)) {
        Provider.of<ReminderProvider>(context, listen: false).fetchReminders();
      }
    }
  }

  IconData _roleIcon(UserRole role) => switch (role) {
        UserRole.dokter => Icons.medical_services_outlined,
        UserRole.manajemen => Icons.admin_panel_settings_outlined,
        UserRole.admin => Icons.storefront_outlined,
      };

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar?'),
        content: const Text('Anda akan keluar dari aplikasi.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await Provider.of<AuthProvider>(context, listen: false).logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final permissions = Provider.of<MenuPermissionProvider>(context);
    final user = auth.currentUser!;
    final navItems = _visibleNavItems(user.role, permissions);

    if (_selectedIndex >= navItems.length) {
      _selectedIndex = 0;
    }

    return Scaffold(
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _roleIcon(user.role),
                          size: 16,
                          color: AppTheme.primaryColor,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${user.displayName} • ${user.role.label}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Keluar',
                    onPressed: _logout,
                    icon: const Icon(Icons.logout),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _selectedIndex,
              children: navItems.map((item) => item.screen).toList(),
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (int index) {
          setState(() => _selectedIndex = index);
        },
        backgroundColor: AppTheme.glassSurface,
        elevation: 8,
        destinations: navItems.map((item) => item.destination).toList(),
      ),
    );
  }
}

