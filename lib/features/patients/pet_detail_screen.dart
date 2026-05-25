import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/pet_model.dart';
import 'pet_provider.dart';
import 'add_medical_record_screen.dart';
import 'edit_patient_screen.dart';

class PetDetailScreen extends StatefulWidget {
  final PetModel pet; // Menerima data hewan dari halaman sebelumnya

  const PetDetailScreen({super.key, required this.pet});

  @override
  State<PetDetailScreen> createState() => _PetDetailScreenState();
}

class _PetDetailScreenState extends State<PetDetailScreen> {
  @override
  void initState() {
    super.initState();
    // Begitu halaman dibuka, langsung cari rekam medis hewan ini
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<PetProvider>(
        context,
        listen: false,
      ).fetchMedicalRecords(widget.pet.id!);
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
        title: Text('Profil ${widget.pet.petName}'),
        actions: [
          // TOMBOL EDIT DI POJOK KANAN ATAS
          if (currentOwner != null) // Pastikan data owner sudah ke-load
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

      body: Column(
        children: [
          // --- BAGIAN 1: KARTU PROFIL HEWAN ---
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: const Color(0xFF009688),
            child: Card(
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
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
                    ),
                    // Menampilkan data terbaru
                    Text(
                      '${currentPet.species} • ${currentPet.gender} • Umur: ${currentPet.displayAge}',
                      style: const TextStyle(color: Colors.grey),
                    ),
                    const Divider(height: 24),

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
                          Text(
                            'Pemilik: ${currentOwner.name}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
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
            ),
          ),
          // --- BAGIAN 2: DAFTAR REKAM MEDIS ---
          Expanded(
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : provider.medicalRecords.isEmpty
                ? const Center(child: Text('Belum ada riwayat rekam medis.'))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: provider.medicalRecords.length,
                    itemBuilder: (context, index) {
                      final record = provider.medicalRecords[index];
                      // Mengubah format tanggal agar lebih enak dibaca
                      final formattedDate =
                          "${record.checkupDate.day}-${record.checkupDate.month}-${record.checkupDate.year}";
                      final isVoided = record.isVoid;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        // Jika dibatalkan, beri warna latar belakang merah tipis
                        color: isVoided ? Colors.red.shade50 : Colors.white,
                        child: ExpansionTile(
                          leading: Icon(
                            Icons.medical_services,
                            color: isVoided ? Colors.grey : Colors.teal,
                          ),
                          title: Row(
                            children: [
                              Text(
                                'Tgl: $formattedDate',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 8),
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
                          // Jika di-void, coret teks diagnosanya
                          subtitle: Text(
                            'Diagnosa: ${record.diagnosis}',
                            style: TextStyle(
                              decoration: isVoided
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                              color: isVoided ? Colors.grey : Colors.black87,
                            ),
                          ),
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16.0),
                              decoration: BoxDecoration(
                                color: isVoided
                                    ? Colors.red.shade50.withOpacity(0.5)
                                    : Colors.grey.shade50,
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
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        '🌡️ Suhu: ${record.temperature} °C',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Divider(height: 24),
                                  const Text(
                                    'Anamnesa:',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.teal,
                                    ),
                                  ),
                                  Text(
                                    record.anamnesis,
                                    style: TextStyle(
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
                                  Text(
                                    record.treatment,
                                    style: TextStyle(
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
                                  Text(
                                    record.medicineText,
                                    style: TextStyle(
                                      decoration: isVoided
                                          ? TextDecoration.lineThrough
                                          : TextDecoration.none,
                                    ),
                                  ),

                                  // TOMBOL PEMBATALAN (Hanya muncul jika rekam medis belum di-void)
                                  if (!isVoided) ...[
                                    const Divider(height: 24),
                                    if (record.isPaid)
                                      const Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          Icon(
                                            Icons.lock,
                                            size: 16,
                                            color: Colors.grey,
                                          ),
                                          SizedBox(width: 8),
                                          Text(
                                            'Data terkunci (Sudah Lunas di Kasir)',
                                            style: TextStyle(
                                              color: Colors.grey,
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
                                              // Tampilkan dialog konfirmasi pembatalan transaksi (Voiding)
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
                                                        ); // Tutup dialog
                                                        // Panggil fungsi voiding dari provider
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
                                                                  Colors.orange,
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
          ),
        ],
      ),

      // --- TOMBOL TAMBAH REKAM MEDIS ---
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // Pindah ke halaman form dengan membawa ID dan Nama hewan
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddMedicalRecordScreen(
                petId: widget.pet.id!,
                petName: widget.pet.petName,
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
