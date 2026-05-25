import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'pet_provider.dart';
import 'add_patient_screen.dart';
import 'pet_detail_screen.dart';

class PatientListScreen extends StatefulWidget {
  const PatientListScreen({super.key});

  @override
  State<PatientListScreen> createState() => _PatientListScreenState();
}

class _PatientListScreenState extends State<PatientListScreen> {
  @override
  void initState() {
    super.initState();
    // Meminta Provider mengambil data dari Firebase saat layar pertama kali dibuka
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<PetProvider>(context, listen: false).fetchData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Pasien')),
      // Menggunakan Consumer untuk mendengarkan perubahan data di PetProvider
      body: Consumer<PetProvider>(
        builder: (context, provider, child) {
          // 1. Jika sedang loading, tampilkan indikator loading
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          // 2. Jika daftar kosong
          if (provider.pets.isEmpty) {
            return const Center(
              child: Text('Belum ada pasien terdaftar. Silakan tambah data.'),
            );
          }

          // 3. Tampilkan daftar pasien yang ada di database
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: provider.pets.length,
            itemBuilder: (context, index) {
              final pet = provider.pets[index];
              return Dismissible(
                key: Key(pet.id!), // Key wajib unik, kita pakai ID hewannya
                direction: DismissDirection
                    .endToStart, // Hanya bisa digeser dari kanan ke kiri
                // Tampilan latar belakang saat digeser (Warna merah + Ikon tong sampah)
                background: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(
                      16,
                    ), // Samakan dengan lengkungan Card modern kita
                  ),
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20.0),
                  child: const Icon(
                    Icons.delete,
                    color: Colors.white,
                    size: 30,
                  ),
                ),

                // Minta konfirmasi sebelum benar-benar dihapus
                confirmDismiss: (direction) async {
                  return await showDialog(
                    context: context,
                    builder: (BuildContext context) {
                      return AlertDialog(
                        title: const Text("Konfirmasi Hapus"),
                        content: Text(
                          "Yakin ingin menghapus pasien ${pet.petName} beserta seluruh rekam medisnya?",
                        ),
                        actions: [
                          TextButton(
                            onPressed: () =>
                                Navigator.of(context).pop(false), // Batal
                            child: const Text("Batal"),
                          ),
                          TextButton(
                            onPressed: () =>
                                Navigator.of(context).pop(true), // Lanjut hapus
                            child: const Text(
                              "Hapus",
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },

                // Aksi yang dijalankan jika user menekan tombol "Hapus" di dialog
                onDismissed: (direction) {
                  // Panggil fungsi hapus dari provider
                  provider.deletePet(pet.id!);

                  // Tampilkan notifikasi kecil di bawah layar
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${pet.petName} berhasil dihapus.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                },

                // Ini adalah Card pasien asli yang sudah kita buat sebelumnya
                child: Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFF009688),
                      child: Icon(Icons.pets, color: Colors.white),
                    ),
                    title: Text(
                      pet.petName,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${pet.species} • Pemilik: ${provider.getOwnerName(pet.ownerId)}',
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PetDetailScreen(pet: pet),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          );
        },
      ),

      // Tombol mengambang di pojok kanan bawah
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // Navigasi ke Layar Tambah Pasien
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddPatientScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Tambah Pasien'),
        backgroundColor: const Color(0xFF009688),
        foregroundColor: Colors.white,
      ),
    );
  }
}
