import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/glass_widgets.dart';
import '../../core/theme.dart';
import '../auth/auth_provider.dart';
import '../inventory/inventory_provider.dart';
import '../patients/pet_provider.dart';
import '../reminders/notification_list_screen.dart';
import '../reminders/reminder_provider.dart';
import 'dashboard_provider.dart';
import 'revenue_chart_widget.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<PetProvider>(context, listen: false).fetchData();
      Provider.of<InventoryProvider>(context, listen: false).fetchItems();
      Provider.of<DashboardProvider>(context, listen: false).fetchTransactions();
      Provider.of<ReminderProvider>(context, listen: false)
          .loadNotificationHistory();
    });
  }

  Widget _buildNotificationBell(BuildContext context) {
    final unread =
        Provider.of<ReminderProvider>(context).unreadNotificationCount;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          tooltip: 'Notifikasi',
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const NotificationListScreen(),
              ),
            );
          },
          icon: const Icon(Icons.notifications_outlined),
          style: IconButton.styleFrom(
            backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15),
            foregroundColor: AppTheme.primaryColor,
          ),
        ),
        if (unread > 0)
          Positioned(
            right: 6,
            top: 6,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
              child: Text(
                unread > 99 ? '99+' : '$unread',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final petProvider = Provider.of<PetProvider>(context);
    final inventoryProvider = Provider.of<InventoryProvider>(context);
    final dashboardProvider = Provider.of<DashboardProvider>(context);

    // Hitung metrics
    final totalPatients = petProvider.pets.length;
    final totalInventory = inventoryProvider.items.length;
    final lowStockItems = inventoryProvider.items
        .where((item) => item.stock < 5)
        .length;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: RefreshIndicator(
        onRefresh: () async {
          await petProvider.fetchData();
          await inventoryProvider.fetchItems();
          await dashboardProvider.fetchTransactions();
          await Provider.of<ReminderProvider>(context, listen: false)
              .loadNotificationHistory();
        },
        child: Stack(
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: AppTheme.backgroundGradient,
              ),
            ),
            SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header title
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'Dashboard',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Pantau performa klinik Anda',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (auth.currentUser?.isDokter ?? false)
                          _buildNotificationBell(context),
                      ],
                    ),
                  ),
                  // METRICS GRID
                  const Text(
                    'Ringkasan',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildMetricCard(
                          title: 'Pasien',
                          value: totalPatients.toString(),
                          subtitle: 'Terdaftar',
                          icon: Icons.pets,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildMetricCard(
                          title: 'Gudang',
                          value: totalInventory.toString(),
                          subtitle: 'Item',
                          icon: Icons.inventory,
                          color: Colors.orange.shade600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildMetricCard(
                          title: 'Stok Rendah',
                          value: lowStockItems.toString(),
                          subtitle: 'Perhatian',
                          icon: Icons.warning_rounded,
                          color: Colors.red.shade500,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildMetricCard(
                          title: 'Pemasukan',
                          value: formatRupiah(dashboardProvider.todayRevenue),
                          subtitle: 'Hari ini',
                          icon: Icons.trending_up,
                          color: Colors.green.shade600,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 32),

                  const RevenueChartWidget(),

                  const SizedBox(height: 32),

                  // TODAY'S CASES
                  const Text(
                    'Kasus Hari Ini',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  _buildTodaysCasesList(petProvider),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 8),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildTodaysCasesList(PetProvider petProvider) {
    if (petProvider.pets.isEmpty) {
      return GlassCard(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(Icons.inbox_rounded, size: 48, color: AppTheme.textMuted),
            const SizedBox(height: 16),
            Text(
              'Belum ada kasus hari ini',
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Klinik Anda sedang santai. Semua pasien sudah ditangani!',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
          ],
        ),
      );
    }

    // Tampilkan 3 pasien terakhir
    final recentPets = petProvider.pets.take(3).toList();

    return Column(
      children: recentPets.asMap().entries.map((entry) {
        final index = entry.key;
        final pet = entry.value;
        return Padding(
          padding: EdgeInsets.only(
            bottom: index < recentPets.length - 1 ? 12 : 0,
          ),
          child: GlassCard(
            padding: const EdgeInsets.all(12),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              leading: CircleAvatar(
                backgroundColor: AppTheme.primaryColor.withOpacity(0.2),
                child: const Icon(Icons.pets, color: AppTheme.primaryColor),
              ),
              title: Text(
                pet.petName,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${pet.species} • ${pet.gender}',
                style: const TextStyle(fontSize: 12),
              ),
              trailing: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Aktif',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.green,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
