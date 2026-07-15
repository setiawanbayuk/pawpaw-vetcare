import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/glass_widgets.dart';
import '../../core/search_debounce.dart';
import '../../core/theme.dart';
import '../../core/formatters.dart';
import '../../models/inventory_model.dart';
import 'inventory_form_screen.dart';
import 'inventory_provider.dart';

class InventoryListScreen extends StatefulWidget {
  const InventoryListScreen({super.key});

  @override
  State<InventoryListScreen> createState() => _InventoryListScreenState();
}

class _InventoryListScreenState extends State<InventoryListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final _searchDebouncer = SearchDebouncer();
  String _searchQuery = '';
  int _selectedTabIndex = 0;

  static const _categories = [
    null,
    'Obat',
    'Makanan',
    'Aksesoris',
    'Jasa',
    'Lainnya',
  ];

  @override
  void dispose() {
    _searchDebouncer.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<InventoryModel> _filterItems(List<InventoryModel> items) {
    if (_searchQuery.isEmpty) return items;
    final query = _searchQuery.toLowerCase();
    return items.where((item) {
      return item.name.toLowerCase().contains(query) ||
          item.alias.toLowerCase().contains(query) ||
          item.category.toLowerCase().contains(query) ||
          item.unit.toLowerCase().contains(query);
    }).toList();
  }

  List<InventoryModel> _itemsForActiveTab(InventoryProvider provider) {
    final category = _categories[_selectedTabIndex];
    final source = category == null
        ? provider.items
        : provider.items.where((i) => i.category == category).toList();
    return _filterItems(source);
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<InventoryProvider>(context);
    final activeItems = _itemsForActiveTab(provider);

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: AppTheme.backgroundGradient,
            ),
          ),
          provider.isLoading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header title
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Gudang Inventaris & Stok',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Kelola stok barang klinik',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Custom Tab Bar
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildTabButton('Semua', 0, provider),
                            const SizedBox(width: 10),
                            _buildTabButton('💊 Obat', 1, provider),
                            const SizedBox(width: 10),
                            _buildTabButton('🍖 Makanan', 2, provider),
                            const SizedBox(width: 10),
                            _buildTabButton('🧸 Aksesoris', 3, provider),
                            const SizedBox(width: 10),
                            _buildTabButton('🔧 Jasa', 4, provider),
                            const SizedBox(width: 10),
                            _buildTabButton('📦 Lainnya', 5, provider),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: GlassCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (value) {
                            _searchDebouncer.run(() {
                              if (mounted) {
                                setState(() => _searchQuery = value);
                              }
                            });
                          },
                          decoration: InputDecoration(
                            hintText: 'Cari barang, kategori, atau satuan...',
                            hintStyle: const TextStyle(
                              color: AppTheme.textMuted,
                            ),
                            prefixIcon: const Icon(
                              Icons.search,
                              color: AppTheme.textMuted,
                            ),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? GestureDetector(
                                    onTap: () {
                                      _searchController.clear();
                                      setState(() => _searchQuery = '');
                                    },
                                    child: const Icon(
                                      Icons.clear,
                                      color: AppTheme.textMuted,
                                    ),
                                  )
                                : null,
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: _buildItemTable(activeItems, provider),
                    ),
                  ],
                ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const InventoryFormScreen(),
            ),
          );
        },
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildTabButton(String label, int index, InventoryProvider provider) {
    final isSelected = _selectedTabIndex == index;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedTabIndex = index;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primaryColor.withOpacity(0.2)
              : AppTheme.glassSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : Colors.transparent,
            width: isSelected ? 2 : 0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppTheme.primaryColor : AppTheme.textSecondary,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildItemTable(List<InventoryModel> items, InventoryProvider provider) {
    if (items.isEmpty) {
      return Expanded(
        child: Center(
          child: GlassCard(
            margin: const EdgeInsets.symmetric(horizontal: 24),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.search_off, size: 48, color: AppTheme.primaryColor),
                const SizedBox(height: 16),
                Text(
                  'Barang tidak ditemukan',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8),
                Text(
                  'Coba gunakan kata kunci lain',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final isLowStock = item.stock <= 5;

        return GlassCard(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: _getCategoryColor(item.category),
              child: Icon(_getCategoryIcon(item.category), color: Colors.white),
            ),
            title: Text(
              item.name,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Jual: ${formatRupiah(item.sellingPrice)} / ${item.unit}',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                Text(
                  item.purchasePrice > 0
                      ? 'Beli: ${formatRupiah(item.purchasePrice)} • Margin ${item.marginPercent.toStringAsFixed(0)}% (${formatRupiah(item.marginAmount)})'
                      : 'Beli: belum diisi',
                  style: TextStyle(
                    fontSize: 12,
                    color: item.purchasePrice > 0
                        ? (item.marginAmount >= 0
                            ? Colors.green.shade600
                            : Colors.red.shade400)
                        : Colors.grey.shade600,
                  ),
                ),
                if (item.alias.trim().isNotEmpty)
                  Text(
                    'Nota: ${item.alias}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isLowStock
                        ? Colors.red.withOpacity(0.18)
                        : AppTheme.primaryColor.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Stok: ${item.stock}',
                    style: TextStyle(
                      color: isLowStock
                          ? Colors.red.shade200
                          : AppTheme.primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) async {
                    if (value == 'edit') {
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
      case 'Jasa':
        return Icons.medical_services;
      default:
        return Icons.category;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Obat':
        return Colors.teal;
      case 'Makanan':
        return Colors.orange;
      case 'Aksesoris':
        return Colors.purple;
      case 'Jasa':
        return Colors.blue;
      default:
        return AppTheme.primaryColor.withOpacity(0.18);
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
