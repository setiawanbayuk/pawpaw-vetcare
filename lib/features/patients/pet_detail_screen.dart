import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/glass_widgets.dart';
import '../../core/theme.dart';
import '../../models/pet_model.dart';
import 'pet_provider.dart';
import 'add_medical_record_screen.dart';
import 'edit_patient_screen.dart';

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
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<PetProvider>(context);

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
                        const CircleAvatar(
                          radius: 30,
                          backgroundColor: Color(0xFFE0F2F1),
                          child: Icon(
                            Icons.pets,
                            size: 30,
                            color: Color(0xFF009688),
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
                  const Text(
                    'Riwayat Rekam Medis',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  if (provider.isLoading)
                    const Center(child: CircularProgressIndicator())
                  else if (provider.medicalRecords.isEmpty)
                    GlassCard(
                      padding: const EdgeInsets.all(24),
                      child: const Column(
                        children: [
                          Icon(Icons.history, size: 48, color: Colors.teal),
                          SizedBox(height: 16),
                          Text(
                            'Belum ada riwayat rekam medis.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ],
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

                        final prescribedMedicineText =
                            record.prescribedMedicines.isEmpty
                            ? 'Tidak ada'
                            : record.prescribedMedicines
                                  .map((m) => '${m.name} x${m.qty}')
                                  .join(', ');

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
                              color: isVoided ? Colors.grey : Colors.teal,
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
                                  color: isVoided
                                      ? const Color(0xFFFFF1F1)
                                      : const Color(0xFFF8FAFC),
                                  borderRadius: const BorderRadius.vertical(
                                    bottom: Radius.circular(12),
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
                                          '⚖️ Berat: ${record.weight} Kg',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: isVoided
                                                ? Colors.grey.shade600
                                                : const Color(0xFF1F2937),
                                          ),
                                        ),
                                        Text(
                                          '🌡️ Suhu: ${record.temperature} °C',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: isVoided
                                                ? Colors.grey.shade600
                                                : const Color(0xFF1F2937),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Divider(
                                      height: 24,
                                      color: Color(0xFFCBD5E1),
                                    ),

                                    const Text(
                                      'Anamnesa:',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.teal,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      record.anamnesis,
                                      style: TextStyle(
                                        color: isVoided
                                            ? Colors.grey.shade600
                                            : const Color(0xFF334155),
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
                                        color: Colors.teal,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      record.treatment,
                                      style: TextStyle(
                                        color: isVoided
                                            ? Colors.grey.shade600
                                            : const Color(0xFF334155),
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
                                        color: Colors.teal,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      record.medicineText,
                                      style: TextStyle(
                                        color: isVoided
                                            ? Colors.grey.shade600
                                            : const Color(0xFF334155),
                                        decoration: isVoided
                                            ? TextDecoration.lineThrough
                                            : TextDecoration.none,
                                      ),
                                    ),

                                    if (!isVoided) ...[
                                      const Divider(
                                        height: 24,
                                        color: Color(0xFFCBD5E1),
                                      ),
                                      if (record.isPaid)
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.end,
                                          children: [
                                            Icon(
                                              Icons.lock,
                                              size: 16,
                                              color: Colors.grey.shade600,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Data terkunci (Sudah Lunas di Kasir)',
                                              style: TextStyle(
                                                color: Colors.grey.shade700,
                                                fontStyle: FontStyle.italic,
                                              ),
                                            ),
                                          ],
                                        )
                                      else
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.end,
                                          children: [
                                            TextButton.icon(
                                              onPressed: () {
                                                showDialog(
                                                  context: context,
                                                  builder: (context) => AlertDialog(
                                                    title: const Text(
                                                      'Batalkan Pemeriksaan?',
                                                    ),
                                                    content: const Text(
                                                      'Tindakan ini akan membatalkan rekam medis secara permanen dan otomatis mengembalikan stok obat yang digunakan ke gudang.',
                                                    ),
                                                    actions: [
                                                      TextButton(
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                              context,
                                                            ),
                                                        child: const Text(
                                                          'Kembali',
                                                        ),
                                                      ),
                                                      TextButton(
                                                        onPressed: () async {
                                                          Navigator.pop(
                                                            context,
                                                          );
                                                          await provider
                                                              .voidMedicalRecord(
                                                                record,
                                                              );
                                                          if (context.mounted) {
                                                            ScaffoldMessenger.of(
                                                              context,
                                                            ).showSnackBar(
                                                              const SnackBar(
                                                                content: Text(
                                                                  'Pemeriksaan berhasil dibatalkan & Stok dikembalikan!',
                                                                ),
                                                                backgroundColor:
                                                                    Colors
                                                                        .orange,
                                                              ),
                                                            );
                                                          }
                                                        },
                                                        child: const Text(
                                                          'Ya, Batalkan',
                                                          style: TextStyle(
                                                            color: Colors.red,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                );
                                              },
                                              icon: const Icon(
                                                Icons.cancel,
                                                color: Colors.red,
                                              ),
                                              label: const Text(
                                                'Batalkan Periksa (Void)',
                                                style: TextStyle(
                                                  color: Colors.red,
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
      floatingActionButton: FloatingActionButton.extended(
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
        icon: const Icon(Icons.add),
        label: const Text('Rekam Medis'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
    );
  }
}
