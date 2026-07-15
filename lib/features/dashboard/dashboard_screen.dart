import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../models/transaction_model.dart';
import '../../core/glass_widgets.dart';
import '../../core/permission_helper.dart';
import '../../core/theme.dart';
import '../inventory/inventory_provider.dart';
import '../patients/pet_detail_screen.dart';
import '../patients/pet_provider.dart';
import '../reminders/notification_list_screen.dart';
import '../reminders/reminder_provider.dart';
import 'main_navigation_screen.dart';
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
      Provider.of<ReminderProvider>(context, listen: false)
          .loadNotificationHistory();
      if (context.canManageMedicalRecords) {
        Provider.of<PetProvider>(context, listen: false).fetchTodaysCases();
      }
    });
  }

  Widget _buildNotificationBell() {
    return Selector<ReminderProvider, int>(
      selector: (_, p) => p.unreadNotificationCount,
      builder: (context, unread, _) {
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
      },
    );
  }

  Future<void> _onRefresh() async {
    final canRegister = context.canRegisterPatients;
    final canManageMedical = context.canManageMedicalRecords;
    final canReminders = context.canManageReminders;
    final futures = <Future<void>>[
      Provider.of<InventoryProvider>(context, listen: false)
          .fetchItems(force: true),
      Provider.of<DashboardProvider>(context, listen: false)
          .fetchTransactions(force: true),
      Provider.of<ReminderProvider>(context, listen: false)
          .loadNotificationHistory(),
    ];

    if (canRegister || canManageMedical) {
      futures.add(
        Provider.of<PetProvider>(context, listen: false).fetchData(force: true),
      );
    }
    if (canManageMedical) {
      futures.add(
        Provider.of<PetProvider>(context, listen: false)
            .fetchTodaysCases(force: true),
      );
    }
    if (canReminders) {
      futures.add(
        Provider.of<ReminderProvider>(context, listen: false)
            .fetchReminders(force: true),
      );
    }

    await Future.wait(futures);
  }

  String _formatTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: RefreshIndicator(
        onRefresh: _onRefresh,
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
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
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
                        if (context.canManageReminders)
                          _buildNotificationBell(),
                      ],
                    ),
                  ),
                  const Text(
                    'Ringkasan',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  _buildMetricsGrid(),
                  const SizedBox(height: 32),
                  const RevenueChartWidget(),
                  _buildOutstandingSection(),
                  if (context.canManageMedicalRecords) ...[
                    const SizedBox(height: 32),
                    const Text(
                      'Kasus Hari Ini',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    _buildTodaysCasesSection(),
                  ],
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricsGrid() {
    return Selector2<PetProvider, InventoryProvider, (int, int, int, Map<String, double>)>(
      selector: (_, pet, inv) => (
        pet.pets.length,
        inv.items.length,
        inv.items.where((item) => item.stock < 5).length,
        DashboardProvider.purchasePriceMap(inv.items),
      ),
      builder: (context, metrics, _) {
        final (totalPatients, totalInventory, lowStockItems, priceMap) = metrics;
        return Selector<DashboardProvider, (double, double)>(
          selector: (_, p) => (p.todayRevenue, p.todayProfit(priceMap)),
          builder: (context, revenueData, _) {
            final (todayRevenue, todayProfit) = revenueData;
            final dashboard = Provider.of<DashboardProvider>(context);
            final nav = MainNavigationScreen.of(context);

            return Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricCard(
                        title: 'Pasien',
                        value: totalPatients.toString(),
                        subtitle: 'Terdaftar',
                        icon: Icons.pets,
                        color: AppTheme.primaryColor,
                        onTap: () => nav?.goToTab('Pasien'),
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
                        onTap: () => nav?.goToTab('Gudang'),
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
                        onTap: () => nav?.goToTab('Gudang'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildMetricCard(
                        title: 'Kas Masuk',
                        value: formatRupiah(todayRevenue),
                        subtitle: 'Hari ini',
                        icon: Icons.trending_up,
                        color: Colors.green.shade600,
                        onTap: () => nav?.goToTab('Kasir'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricCard(
                        title: 'Piutang',
                        value: formatRupiah(dashboard.totalOutstanding),
                        subtitle: dashboard.outstandingCount > 0
                            ? '${dashboard.outstandingCount} belum lunas'
                            : 'Semua lunas',
                        icon: Icons.pending_actions_outlined,
                        color: Colors.orange.shade700,
                        onTap: () => nav?.goToPosPiutangTab(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildMetricCard(
                        title: 'Untung Bersih',
                        value: formatRupiah(todayProfit),
                        subtitle: todayProfit > 0
                            ? 'Margin laba hari ini'
                            : 'Isi harga beli di gudang',
                        icon: Icons.savings_outlined,
                        color: Colors.teal.shade400,
                        onTap: () => nav?.goToTab('Kasir'),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: GlassCard(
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
                      color: color.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: color, size: 22),
                  ),
                  if (onTap != null)
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 14,
                      color: AppTheme.textMuted.withValues(alpha: 0.8),
                    ),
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
        ),
      ),
    );
  }

  Widget _buildOutstandingSection() {
    return Selector<DashboardProvider, (double, int, List<TransactionModel>)>(
      selector: (_, p) => (
        p.totalOutstanding,
        p.outstandingCount,
        p.outstandingTransactions.take(5).toList(),
      ),
      builder: (context, data, _) {
        final (total, count, recent) = data;
        if (count == 0) return const SizedBox.shrink();

        final nav = MainNavigationScreen.of(context);

        return Padding(
          padding: const EdgeInsets.only(top: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Piutang Belum Lunas',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => nav?.goToPosPiutangTab(),
                    child: const Text('Lihat Semua'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              GlassCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.account_balance_wallet_outlined,
                        color: Colors.orange.shade700),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            formatRupiah(total),
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.orange.shade700,
                            ),
                          ),
                          Text(
                            '$count tagihan menunggu pelunasan',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ...recent.map((tx) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => nav?.goToPosPiutangTab(),
                      child: GlassCard(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tx.customerNote ??
                                        (tx.items.isNotEmpty
                                            ? tx.items.first.name
                                            : 'Tagihan'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Sisa ${formatRupiah(tx.balanceDue)} dari ${formatRupiah(tx.totalAmount)}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.orange.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              tx.paymentStatus.label,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Colors.orange.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTodaysCasesSection() {
    return Selector<PetProvider, (bool, int)>(
      selector: (_, p) => (p.isLoadingTodaysCases, p.todaysCases.length),
      builder: (context, data, _) {
        final provider = Provider.of<PetProvider>(context, listen: false);
        final (isLoading, _) = data;

        if (isLoading && provider.todaysCases.isEmpty) {
          return const SizedBox(
            width: double.infinity,
            child: GlassCard(
              padding: EdgeInsets.symmetric(vertical: 40, horizontal: 24),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        final cases = provider.todaysCases;
        if (cases.isEmpty) {
          return SizedBox(
            width: double.infinity,
            child: GlassCard(
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(Icons.inbox_rounded, size: 48, color: AppTheme.textMuted),
                  const SizedBox(height: 16),
                  const Text(
                    'Belum ada kasus hari ini',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Klinik Anda sedang santai. Semua pasien sudah ditangani!',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                  ),
                ],
              ),
            ),
          );
        }

        return Column(
          children: cases.map((record) {
            final pet = provider.getPetById(record.petId);
            final patientInfo = provider.getPatientOwnerInfo(record.petId);
            final diagnosis = record.diagnosis.trim().isNotEmpty
                ? record.diagnosis
                : record.anamnesis;

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: pet == null
                      ? null
                      : () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  PetDetailScreen(pet: pet),
                            ),
                          );
                        },
                  child: GlassCard(
                    padding: const EdgeInsets.all(12),
                    child: ListTile(
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 8),
                      leading: CircleAvatar(
                        backgroundColor:
                            AppTheme.primaryColor.withValues(alpha: 0.2),
                        child: const Icon(
                          Icons.medical_services,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                      title: Text(
                        patientInfo['petName'] ?? 'Pasien',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(
                            diagnosis,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Pemilik: ${patientInfo['ownerName']}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: record.isPaid
                                  ? Colors.green.withValues(alpha: 0.15)
                                  : Colors.orange.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              record.isPaid
                                  ? 'Lunas'
                                  : record.linkedTransactionId != null
                                      ? 'Cicilan'
                                      : 'Belum Bayar',
                              style: TextStyle(
                                fontSize: 11,
                                color: record.isPaid
                                    ? Colors.green
                                    : record.linkedTransactionId != null
                                        ? Colors.orange
                                        : Colors.orange,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _formatTime(record.checkupDate),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
