import 'package:flutter/material.dart';
import 'package:pawpaw/features/pos/pos_screen.dart';
import 'package:provider/provider.dart';
import '../patients/pet_provider.dart';
import '../patients/patient_list_screen.dart';
import '../inventory/inventory_provider.dart';
import '../inventory/inventory_list_screen.dart';
import '../pos/transaction_list_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    // Tarik data secara otomatis saat dashboard dibuka agar insight-nya terisi
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<PetProvider>(context, listen: false).fetchData();
      Provider.of<InventoryProvider>(context, listen: false).fetchItems();
    });
  }

  @override
  Widget build(BuildContext context) {
    final petProvider = Provider.of<PetProvider>(context);
    final inventoryProvider = Provider.of<InventoryProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('PawPaw Clinic'),
        centerTitle: true,
        elevation: 0,
      ),
      // RefreshIndicator agar user bisa tarik layar ke bawah untuk refresh data
      body: RefreshIndicator(
        onRefresh: () async {
          await petProvider.fetchData();
          await inventoryProvider.fetchItems();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- TEKS SELAMAT DATANG ---
              const Text(
                'Halo, Admin! 👋',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              const Text(
                'Ringkasan klinik hari ini:',
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
              const SizedBox(height: 24),

              // --- BAGIAN INSIGHT (KARTU STATISTIK) ---
              Row(
                children: [
                  Expanded(
                    child: _buildInsightCard(
                      title: 'Total Pasien',
                      value: petProvider.isLoading
                          ? '...'
                          : '${petProvider.pets.length}',
                      icon: Icons.pets,
                      color: Colors.teal,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildInsightCard(
                      title: 'Total Barang',
                      value: inventoryProvider.isLoading
                          ? '...'
                          : '${inventoryProvider.items.length}',
                      icon: Icons.inventory_2,
                      color: Colors.orange,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // --- BAGIAN MENU UTAMA ---
              const Text(
                'Menu Utama',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              _buildMenuCard(
                context: context,
                title: 'Pasien & Rekam Medis',
                subtitle: 'Kelola data hewan dan riwayat periksa',
                icon: Icons.monitor_heart,
                colors: [Colors.teal.shade400, Colors.teal.shade700],
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const PatientListScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),

              _buildMenuCard(
                context: context,
                title: 'Gudang & Stok',
                subtitle: 'Kelola obat, makanan, dan aksesoris',
                icon: Icons.inventory,
                colors: [Colors.orange.shade400, Colors.deepOrange.shade500],
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const InventoryListScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),

              _buildMenuCard(
                context: context,
                title: 'Kasir / POS',
                subtitle: 'Sistem pembayaran dan transaksi (Segera Hadir)',
                icon: Icons.point_of_sale,
                colors: [Colors.purple.shade400, Colors.deepPurple.shade600],
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const PosScreen()),
                  );
                },
              ),

              const SizedBox(height: 16),

              // --- KARTU MENU LAPORAN TRANSAKSI ---
              _buildMenuCard(
                context: context,
                title: 'Laporan Keuangan',
                subtitle: 'Melihat riwayat nota kasir dan omset',
                icon: Icons.analytics,
                colors: [Colors.blue.shade400, Colors.blue.shade700],
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const TransactionListScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Widget Bantuan untuk Kartu Insight
  Widget _buildInsightCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(color: Colors.grey.shade700, fontSize: 14),
          ),
        ],
      ),
    );
  }

  // Widget Bantuan untuk Tombol Menu Utama
  Widget _buildMenuCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Color> colors,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 4,
      shadowColor: colors.last.withOpacity(0.4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              colors: colors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 32, color: Colors.white),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios,
                color: Colors.white,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
