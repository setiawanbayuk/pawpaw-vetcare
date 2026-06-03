import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/glass_widgets.dart';
import '../../core/theme.dart';
import '../../models/patient_reminder_model.dart';
import '../../models/pet_model.dart';
import '../patients/pet_detail_screen.dart';
import '../patients/pet_provider.dart';
import 'add_reminder_screen.dart';
import 'reminder_provider.dart';

class ReminderListScreen extends StatefulWidget {
  const ReminderListScreen({super.key});

  @override
  State<ReminderListScreen> createState() => _ReminderListScreenState();
}

class _ReminderListScreenState extends State<ReminderListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ReminderProvider>(context, listen: false).fetchReminders();
      Provider.of<ReminderProvider>(context, listen: false)
          .loadNotificationHistory();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _formatDateTime(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final h = date.hour.toString().padLeft(2, '0');
    final min = date.minute.toString().padLeft(2, '0');
    return '$d/$m/${date.year}  $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ReminderProvider>(context);
    final unread = provider.unreadNotificationCount;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(gradient: AppTheme.backgroundGradient),
          ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pengingat Pasien',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Kelola jadwal kontrol & notifikasi lokal',
                        style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                      ),
                      const SizedBox(height: 16),
                      TabBar(
                        controller: _tabController,
                        indicatorColor: AppTheme.primaryColor,
                        labelColor: Colors.white,
                        unselectedLabelColor: AppTheme.textSecondary,
                        tabs: [
                          const Tab(text: 'Jadwal'),
                          Tab(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('Notifikasi'),
                                if (unread > 0) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.red,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '$unread',
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildReminderTab(provider),
                      _buildNotificationTab(provider),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddReminderScreen()),
          );
        },
        backgroundColor: AppTheme.primaryColor,
        icon: const Icon(Icons.add_alarm),
        label: const Text('Pengingat Baru'),
      ),
    );
  }

  Widget _buildReminderTab(ReminderProvider provider) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final active = provider.reminders.where((r) => !r.isCompleted).toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

    if (active.isEmpty) {
      return Center(
        child: GlassCard(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.notifications_none, size: 48, color: AppTheme.textMuted),
              const SizedBox(height: 16),
              const Text(
                'Belum ada pengingat dijadwalkan',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              const Text(
                'Tap tombol + untuk menambah pengingat kontrol pasien',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: provider.fetchReminders,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: active.length,
        itemBuilder: (context, index) {
          final reminder = active[index];
          return _buildReminderCard(reminder, provider);
        },
      ),
    );
  }

  Widget _buildReminderCard(
    PatientReminderModel reminder,
    ReminderProvider provider,
  ) {
    final isOverdue = reminder.isOverdue;
    final statusColor = isOverdue ? Colors.orange : AppTheme.primaryColor;

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  reminder.type,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Spacer(),
              if (isOverdue)
                Text(
                  'Terlewat',
                  style: TextStyle(
                    color: Colors.orange.shade300,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            reminder.title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            reminder.message,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.pets, size: 16, color: AppTheme.textMuted),
              const SizedBox(width: 6),
              Text(
                '${reminder.petName} • ${reminder.ownerName}',
                style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.schedule, size: 16, color: AppTheme.textMuted),
              const SizedBox(width: 6),
              Text(
                _formatDateTime(reminder.scheduledAt),
                style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: () => _openPetDetail(reminder.petId),
                icon: const Icon(Icons.visibility, size: 18),
                label: const Text('Profil'),
              ),
              TextButton.icon(
                onPressed: () => _confirmComplete(reminder, provider),
                icon: const Icon(Icons.check_circle_outline, size: 18),
                label: const Text('Selesai'),
              ),
              TextButton.icon(
                onPressed: () => _confirmDelete(reminder, provider),
                icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                label: const Text('Hapus', style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationTab(ReminderProvider provider) {
    final history = provider.notificationHistory;

    if (history.isEmpty) {
      return Center(
        child: GlassCard(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.inbox_outlined, size: 48, color: AppTheme.textMuted),
              const SizedBox(height: 16),
              const Text(
                'Belum ada notifikasi masuk',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              const Text(
                'Notifikasi pengingat yang sudah muncul akan tampil di sini',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        if (provider.unreadNotificationCount > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: provider.markAllNotificationsAsRead,
                child: const Text('Tandai semua dibaca'),
              ),
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: provider.loadNotificationHistory,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: history.length,
              itemBuilder: (context, index) {
                final item = history[index];
                return GlassCard(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: item.isRead
                          ? Colors.grey.withValues(alpha: 0.2)
                          : AppTheme.primaryColor.withValues(alpha: 0.2),
                      child: Icon(
                        item.isRead
                            ? Icons.notifications_none
                            : Icons.notifications_active,
                        color: item.isRead
                            ? AppTheme.textMuted
                            : AppTheme.primaryColor,
                      ),
                    ),
                    title: Text(
                      item.title,
                      style: TextStyle(
                        fontWeight:
                            item.isRead ? FontWeight.normal : FontWeight.bold,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(item.body),
                        const SizedBox(height: 4),
                        Text(
                          '${item.petName} • ${_formatDateTime(item.receivedAt)}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                    onTap: () async {
                      if (!item.isRead) {
                        await provider.markNotificationAsRead(item.id);
                      }
                      if (item.petId.isNotEmpty) {
                        _openPetDetail(item.petId);
                      }
                    },
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  void _openPetDetail(String petId) {
    final petProvider = Provider.of<PetProvider>(context, listen: false);
    PetModel? pet;
    try {
      pet = petProvider.pets.firstWhere((p) => p.id == petId);
    } catch (_) {
      pet = null;
    }

    if (pet == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Data pasien tidak ditemukan')),
      );
      return;
    }

    final selectedPet = pet;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PetDetailScreen(pet: selectedPet)),
    );
  }

  void _confirmComplete(
    PatientReminderModel reminder,
    ReminderProvider provider,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tandai Selesai?'),
        content: Text('Pengingat "${reminder.title}" akan diarsipkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await provider.completeReminder(reminder);
            },
            child: const Text('Selesai'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(
    PatientReminderModel reminder,
    ReminderProvider provider,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Pengingat?'),
        content: const Text('Pengingat dan notifikasi terjadwal akan dibatalkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await provider.deleteReminder(reminder);
            },
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
