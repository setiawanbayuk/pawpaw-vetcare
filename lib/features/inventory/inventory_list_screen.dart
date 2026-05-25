import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'inventory_provider.dart';
import 'inventory_form_screen.dart';

class InventoryListScreen extends StatefulWidget {
  const InventoryListScreen({super.key});

  @override
  State<InventoryListScreen> createState() => _InventoryListScreenState();
}

class _InventoryListScreenState extends State<InventoryListScreen> {
  @override
  void initState() {
    super.initState();
    // Tarik data dari Firestore saat halaman dibuka
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<InventoryProvider>(context, listen: false).fetchItems();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<InventoryProvider>(context);

    // Filter kategori untuk tab view
    final allItems = provider.items;
    final medicines = provider.items
        .where((i) => i.category == 'Obat')
        .toList();
    final foods = provider.items.where((i) => i.category == 'Makanan').toList();
    final accessories = provider.items
        .where((i) => i.category == 'Aksesoris')
        .toList();

    return DefaultTabController(
      length: 4, // 4 Tab menu filter
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Gudang Inventaris & Stok'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Semua'),
              Tab(text: '💊 Obat'),
              Tab(text: '🍖 Makanan'),
              Tab(text: '🧸 Aksesoris'),
            ],
          ),
        ),
        body: provider.isLoading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  _buildItemTable(allItems, provider),
                  _buildItemTable(medicines, provider),
                  _buildItemTable(foods, provider),
                  _buildItemTable(accessories, provider),
                ],
              ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const InventoryFormScreen(),
              ),
            );
          },
          icon: const Icon(Icons.add),
          label: const Text('Barang Baru'),
          backgroundColor: Colors.teal,
          foregroundColor: Colors.white,
        ),
      ),
    );
  }

  // Widget Pembuat List Data Barang yang Rapi
  Widget _buildItemTable(List<dynamic> items, InventoryProvider provider) {
    if (items.isEmpty) {
      return const Center(child: Text('Tidak ada barang di kategori ini.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final isLowStock = item.stock <= 5; // Cek kondisi stok menipis

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: _getCategoryColor(item.category),
              child: Icon(_getCategoryIcon(item.category), color: Colors.white),
            ),
            title: Text(
              item.name,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            subtitle: Text(
              'Rp ${item.sellingPrice.toStringAsFixed(0)} / ${item.unit}',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Indikator Stok
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isLowStock
                        ? Colors.red.shade50
                        : Colors.teal.shade50,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Stok: ${item.stock}',
                    style: TextStyle(
                      color: isLowStock ? Colors.red : Colors.teal,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                // Menu Pop-up Aksi Edit / Hapus
                PopupMenuButton<String>(
                  onSelected: (value) async {
                    if (value == 'edit') {
                      // UBAH NAVIGASI KE InventoryFormScreen
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => InventoryFormScreen(item: item),
                        ),
                      );
                    } else if (value == 'delete') {
                      _confirmDelete(context, item.id!, item.name, provider);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit, size: 18, color: Colors.blue),
                          SizedBox(width: 8),
                          Text('Edit'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete, size: 18, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Hapus'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Obat':
        return Icons.medication;
      case 'Makanan':
        return Icons.fastfood;
      case 'Aksesoris':
        return Icons.toys;
      default:
        return Icons.category;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Obat':
        return Colors.blue;
      case 'Makanan':
        return Colors.orange;
      case 'Aksesoris':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  void _confirmDelete(
    BuildContext context,
    String id,
    String name,
    InventoryProvider provider,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Barang?'),
        content: Text(
          'Yakin ingin menghapus $name dari daftar gudang inventaris klinik?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await provider.deleteItem(id);
            },
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
