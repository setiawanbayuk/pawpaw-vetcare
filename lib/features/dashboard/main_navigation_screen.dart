import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/user_model.dart';
import '../auth/auth_provider.dart';
import '../inventory/inventory_list_screen.dart';
import '../inventory/inventory_provider.dart';
import '../patients/patient_hub_screen.dart';
import '../patients/pet_provider.dart';
import '../pos/pos_hub_screen.dart';
import '../reminders/reminder_provider.dart';
import 'dashboard_screen.dart';

class _NavItem {
  final Widget screen;
  final NavigationDestination destination;
  final bool Function(UserRole role) canAccess;

  const _NavItem({
    required this.screen,
    required this.destination,
    required this.canAccess,
  });
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 0;

  static const _allNavItems = [
    _NavItem(
      screen: DashboardScreen(),
      destination: NavigationDestination(
        icon: Icon(Icons.dashboard_outlined),
        selectedIcon: Icon(Icons.dashboard),
        label: 'Dashboard',
        tooltip: 'Dashboard',
      ),
      canAccess: _alwaysAllowed,
    ),
    _NavItem(
      screen: PatientHubScreen(),
      destination: NavigationDestination(
        icon: Icon(Icons.pets_outlined),
        selectedIcon: Icon(Icons.pets),
        label: 'Pasien',
        tooltip: 'Pasien & Pengingat',
      ),
      canAccess: _dokterOnly,
    ),
    _NavItem(
      screen: InventoryListScreen(),
      destination: NavigationDestination(
        icon: Icon(Icons.inventory_2_outlined),
        selectedIcon: Icon(Icons.inventory_2),
        label: 'Gudang',
        tooltip: 'Inventori',
      ),
      canAccess: _alwaysAllowed,
    ),
    _NavItem(
      screen: PosHubScreen(),
      destination: NavigationDestination(
        icon: Icon(Icons.point_of_sale_outlined),
        selectedIcon: Icon(Icons.point_of_sale),
        label: 'Kasir',
        tooltip: 'Kasir & Riwayat',
      ),
      canAccess: _alwaysAllowed,
    ),
  ];

  static bool _alwaysAllowed(UserRole role) => true;
  static bool _dokterOnly(UserRole role) => role == UserRole.dokter;

  List<_NavItem> _visibleNavItems(UserRole role) {
    return _allNavItems.where((item) => item.canAccess(role)).toList();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  void _loadData() {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    Provider.of<InventoryProvider>(context, listen: false).fetchItems();

    if (auth.role == UserRole.dokter) {
      Provider.of<PetProvider>(context, listen: false).fetchData();
      Provider.of<ReminderProvider>(context, listen: false).fetchReminders();
    }
  }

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
    final user = auth.currentUser!;
    final navItems = _visibleNavItems(user.role);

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
                          user.isDokter
                              ? Icons.medical_services_outlined
                              : Icons.storefront_outlined,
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
          Expanded(child: navItems[_selectedIndex].screen),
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
