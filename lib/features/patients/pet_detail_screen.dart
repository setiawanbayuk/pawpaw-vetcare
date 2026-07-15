import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/glass_widgets.dart';
import '../../core/permission_helper.dart';
import '../../core/theme.dart';
import '../../models/medical_record_model.dart';
import '../../models/patient_reminder_model.dart';
import '../../models/pet_model.dart';
import '../reminders/add_reminder_screen.dart';
import '../reminders/reminder_provider.dart';
import 'pet_provider.dart';
import 'add_medical_record_screen.dart';
import 'edit_medical_record_screen.dart';
import 'edit_patient_screen.dart';
import '../inventory/inventory_provider.dart';

class PetDetailScreen extends StatefulWidget {
  final PetModel pet;

  const PetDetailScreen({super.key, required this.pet});

  @override
  State<PetDetailScreen> createState() => _PetDetailScreenState();
}

class _PetDetailScreenState extends State<PetDetailScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final petId = widget.pet.id;

      if (petId == null || petId.isEmpty) return;

      Provider.of<PetProvider>(
        context,
        listen: false,
      ).fetchMedicalRecords(petId);
      Provider.of<ReminderProvider>(
        context,
        listen: false,
      ).fetchReminders();
    });
  }

  Future<void> _voidMedicalRecord(
    BuildContext context,
    MedicalRecordModel record,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Batalkan rekam medis?'),
        content: Text(
          'Rekam medis tanggal '
          '${record.checkupDate.day}/${record.checkupDate.month}/${record.checkupDate.year} '
          'akan ditandai VOID.\n\n'
          'Stok obat akan dikembalikan ke gudang. Tindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Ya, Void',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    final petProvider = Provider.of<PetProvider>(context, listen: false);
    final inventoryProvider =
        Provider.of<InventoryProvider>(context, listen: false);
    final success = await petProvider.voidMedicalRecord(record);

    if (!context.mounted) return;
    Navigator.pop(context);

    if (success) {
      await inventoryProvider.fetchItems(force: true);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Rekam medis dibatalkan & stok dikembalikan'),
          backgroundColor: Colors.orange,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal membatalkan rekam medis'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _openEditMedicalRecord(
    BuildContext context,
    MedicalRecordModel record,
    String petName,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditMedicalRecordScreen(
          record: record,
          petName: petName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<PetProvider>(context);
    final reminderProvider = Provider.of<ReminderProvider>(context);

    final currentPet = provider.pets.firstWhere(
      (p) => p.id == widget.pet.id,
      orElse: () => widget.pet,
    );

    final currentOwner = provider.getOwnerById(currentPet.ownerId);

    return Scaffold(
      appBar: AppBar(
        title: Text('Profil ${currentPet.petName}'),
        actions: [
          if (currentOwner != null)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        EditPatientScreen(pet: currentPet, owner: currentOwner),
                  ),
                );
              },
            ),
        ],
      ),
      backgroundColor: AppTheme.backgroundColor,
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(gradient: AppTheme.backgroundGradient),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GlassCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: AppTheme.primaryColor.withOpacity(
                            0.2,
                          ),
                          child: const Icon(
                            Icons.pets,
                            size: 30,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          currentPet.petName,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${currentPet.species} • ${currentPet.gender} • Umur: ${currentPet.displayAge}',
                          style: const TextStyle(color: Colors.grey),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        if (currentOwner != null) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.person,
                                size: 18,
                                color: Colors.grey,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  currentOwner.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${currentOwner.phone} | ${currentOwner.address}',
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Pengingat Kontrol',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AddReminderScreen(
                                preselectedPet: currentPet,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.add_alarm, size: 18),
                        label: const Text('Tambah'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildRemindersSection(
                    reminderProvider.remindersForPet(currentPet.id ?? ''),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Riwayat Rekam Medis',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  if (provider.isLoadingMedicalRecords)
                    const Center(child: CircularProgressIndicator())
                  else if (provider.medicalRecords.isEmpty)
                    Center(
                      child: GlassCard(
                        margin: const EdgeInsets.symmetric(horizontal: 24),
                        padding: const EdgeInsets.all(24),
                        child: const Column(
                          children: [
                            Icon(
                              Icons.history,
                              size: 48,
                              color: AppTheme.primaryColor,
                            ),
                            SizedBox(height: 16),
                            Text(
                              'Belum ada riwayat rekam medis.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: provider.medicalRecords.length,
                      itemBuilder: (context, index) {
                        final record = provider.medicalRecords[index];

                        final formattedDate =
                            '${record.checkupDate.day}-${record.checkupDate.month}-${record.checkupDate.year}';

                        final isVoided = record.isVoid;
                        final canManageRecord = context.canManageMedicalRecords &&
                            !isVoided &&
                            !record.isPaid;

                        return GlassCard(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(0),
                          child: ExpansionTile(
                            tilePadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            leading: Icon(
                              Icons.medical_services,
                              color: isVoided
                                  ? Colors.grey
                                  : AppTheme.primaryColor,
                            ),
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Tgl: $formattedDate',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      decoration: isVoided
                                          ? TextDecoration.lineThrough
                                          : TextDecoration.none,
                                    ),
                                  ),
                                ),
                                if (isVoided)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.red,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'BATAL / VOID',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            subtitle: Text(
                              'Diagnosa: ${record.diagnosis}',
                              style: TextStyle(
                                decoration: isVoided
                                    ? TextDecoration.lineThrough
                                    : TextDecoration.none,
                                color: isVoided
                                    ? Colors.grey.shade500
                                    : Colors.grey.shade700,
                                fontSize: 13,
                              ),
                            ),
                            children: [
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16.0),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: isVoided
                                        ? [
                                            Colors.red.withOpacity(0.10),
                                            Colors.red.withOpacity(0.04),
                                          ]
                                        : [
                                            Colors.white.withOpacity(0.10),
                                            Colors.white.withOpacity(0.04),
                                          ],
                                  ),
                                  borderRadius: const BorderRadius.vertical(
                                    bottom: Radius.circular(12),
                                  ),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.10),
                                    width: 1,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Berat: ${record.weight} Kg',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: isVoided
                                                ? Colors.white54
                                                : Colors.white,
                                          ),
                                        ),
                                        Text(
                                          '🌡️ Suhu: ${record.temperature} °C',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: isVoided
                                                ? Colors.white54
                                                : Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Divider(
                                      height: 24,
                                      color: Colors.white.withOpacity(0.12),
                                    ),
                                    const Text(
                                      'Anamnesa:',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFFE879F9),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      record.anamnesis,
                                      style: TextStyle(
                                        color: isVoided
                                            ? Colors.white54
                                            : Colors.white70,
                                        decoration: isVoided
                                            ? TextDecoration.lineThrough
                                            : TextDecoration.none,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      'Tindakan:',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFFE879F9),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      record.treatment,
                                      style: TextStyle(
                                        color: isVoided
                                            ? Colors.white54
                                            : Colors.white70,
                                        decoration: isVoided
                                            ? TextDecoration.lineThrough
                                            : TextDecoration.none,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      'Obat Diberikan:',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFFE879F9),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      record.medicineText,
                                      style: TextStyle(
                                        color: isVoided
                                            ? Colors.white54
                                            : Colors.white70,
                                        decoration: isVoided
                                            ? TextDecoration.lineThrough
                                            : TextDecoration.none,
                                      ),
                                    ),
                                    if (!isVoided) ...[
                                      Divider(
                                        height: 24,
                                        color: Colors.white.withOpacity(0.12),
                                      ),
                                      if (record.isPaid)
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.end,
                                          children: [
                                            Icon(
                                              Icons.lock,
                                              size: 16,
                                              color: Colors.white54,
                                            ),
                                            const SizedBox(width: 8),
                                            const Text(
                                              'Data terkunci (Sudah Lunas di Kasir)',
                                              style: TextStyle(
                                                color: Colors.white60,
                                                fontStyle: FontStyle.italic,
                                              ),
                                            ),
                                          ],
                                        )
                                      else if (canManageRecord)
                                        Row(
                                          children: [
                                            Expanded(
                                              child: OutlinedButton.icon(
                                                onPressed: () =>
                                                    _openEditMedicalRecord(
                                                  context,
                                                  record,
                                                  currentPet.petName,
                                                ),
                                                icon: const Icon(
                                                  Icons.edit_outlined,
                                                  size: 18,
                                                ),
                                                label: const Text('Edit'),
                                                style: OutlinedButton.styleFrom(
                                                  foregroundColor: Colors.white,
                                                  side: BorderSide(
                                                    color: Colors.white
                                                        .withValues(alpha: 0.3),
                                                  ),
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                    vertical: 12,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: OutlinedButton.icon(
                                                onPressed: () =>
                                                    _voidMedicalRecord(
                                                  context,
                                                  record,
                                                ),
                                                icon: const Icon(
                                                  Icons.block,
                                                  size: 18,
                                                ),
                                                label: const Text('Void'),
                                                style: OutlinedButton.styleFrom(
                                                  foregroundColor:
                                                      Colors.red.shade300,
                                                  side: BorderSide(
                                                    color: Colors.red
                                                        .withValues(alpha: 0.5),
                                                  ),
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                    vertical: 12,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: context.canManageMedicalRecords
          ? FloatingActionButton(
              onPressed: () {
                final petId = currentPet.id ?? widget.pet.id;

                if (petId == null || petId.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('ID hewan tidak ditemukan.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AddMedicalRecordScreen(
                      petId: petId,
                      petName: currentPet.petName,
                    ),
                  ),
                );
              },
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Widget _buildRemindersSection(List<PatientReminderModel> reminders) {
    if (reminders.isEmpty) {
      return GlassCard(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(Icons.notifications_none, color: AppTheme.textMuted),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Belum ada pengingat kontrol untuk pasien ini.',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: reminders.map((reminder) {
        final isOverdue = reminder.isOverdue;
        return GlassCard(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(
                isOverdue ? Icons.warning_amber : Icons.alarm,
                color: isOverdue ? Colors.orange : AppTheme.primaryColor,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reminder.title,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${reminder.type} • ${reminder.scheduledAt.day}/${reminder.scheduledAt.month}/${reminder.scheduledAt.year} ${reminder.scheduledAt.hour.toString().padLeft(2, '0')}:${reminder.scheduledAt.minute.toString().padLeft(2, '0')}',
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
        );
      }).toList(),
    );
  }
}
