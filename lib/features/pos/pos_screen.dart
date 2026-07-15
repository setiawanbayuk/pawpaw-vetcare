import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/glass_widgets.dart';
import '../../core/search_debounce.dart';
import '../../core/theme.dart';
import '../../core/formatters.dart';
import '../../core/permission_helper.dart';
import '../../models/medical_record_model.dart';
import '../../models/inventory_model.dart';
import '../inventory/inventory_provider.dart';
import 'billing_lookup.dart';
import 'payment_utils.dart';
import 'pos_provider.dart';

class PosScreen extends StatefulWidget {
  final bool embedInHub;

  const PosScreen({super.key, this.embedInHub = false});

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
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

  List<InventoryModel> _filteredItems(List<InventoryModel> items) {
    if (_searchQuery.isEmpty) return items;

    final query = _searchQuery.toLowerCase();

    return items.where((item) {
      return item.name.toLowerCase().contains(query) ||
          item.category.toLowerCase().contains(query) ||
          item.unit.toLowerCase().contains(query);
    }).toList();
  }

  List<InventoryModel> _itemsForActiveTab(List<InventoryModel> inventoryItems) {
    final category = _categories[_selectedTabIndex];
    final source = category == null
        ? inventoryItems
        : inventoryItems.where((i) => i.category == category).toList();
    return _filteredItems(source);
  }

  Future<({
    List<QueryDocumentSnapshot<Map<String, dynamic>>> records,
    Map<String, Map<String, String>> patientLabels,
  })> _loadUnpaidMedicalBills() async {
    final snapshots = await Future.wait([
      FirebaseFirestore.instance
          .collection('medical_records')
          .where('isPaid', isEqualTo: false)
          .where('isVoid', isEqualTo: false)
          .get(),
      FirebaseFirestore.instance
          .collection('transactions')
          .where('isRefunded', isEqualTo: false)
          .get(),
    ]);

    final medicalSnapshot = snapshots[0];
    final transactionSnapshot = snapshots[1];

    final billedRecordIds = <String>{
      for (final doc in transactionSnapshot.docs)
        if (doc.data()['relatedMedicalRecordId'] != null)
          doc.data()['relatedMedicalRecordId'] as String,
    };

    final records = medicalSnapshot.docs.where((doc) {
      final data = doc.data();
      if (billedRecordIds.contains(doc.id)) return false;
      final linkedId = data['linkedTransactionId'];
      return linkedId == null || (linkedId is String && linkedId.isEmpty);
    }).toList();

    final petIds = records
        .map((doc) => doc.data()['petId'] as String? ?? '')
        .where((id) => id.isNotEmpty)
        .toSet();

    final patientLabels = await BillingLookup.patientLabelsFor(petIds);

    return (records: records, patientLabels: patientLabels);
  }

  void _showUnpaidMedicalRecords(
    BuildContext context,
    PosProvider posProvider,
    InventoryProvider invProvider,
  ) {
    final rootContext = context;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Tarik Tagihan Klinik'),
          content: SizedBox(
            width: double.maxFinite,
            height: 300,
            child: FutureBuilder<
                ({
                  List<QueryDocumentSnapshot<Map<String, dynamic>>> records,
                  Map<String, Map<String, String>> patientLabels,
                })>(
              future: _loadUnpaidMedicalBills(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.records.isEmpty) {
                  return const Center(
                    child: Text('Tidak ada tagihan tertunda.'),
                  );
                }

                final records = snapshot.data!.records;
                final patientLabels = snapshot.data!.patientLabels;

                return ListView.builder(
                  itemCount: records.length,
                  itemBuilder: (context, index) {
                    final data = records[index].data();

                    final record = MedicalRecordModel.fromMap(
                      data,
                      records[index].id,
                    );

                    final info = patientLabels[record.petId] ??
                        const {'petName': '-', 'ownerName': '-'};

                    return Card(
                      child: ListTile(
                        leading: const Icon(
                          Icons.receipt_long,
                          color: AppTheme.primaryColor,
                        ),
                        title: Text(
                          'Periksa Tgl: ${record.checkupDate.day}/${record.checkupDate.month}/${record.checkupDate.year}',
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Pasien: ${info['petName']}'),
                            Text('Pemilik: ${info['ownerName']}'),
                            const SizedBox(height: 4),
                            Text('Keluhan: ${record.anamnesis}'),
                            if (record.prescribedMedicines.isEmpty)
                              const Text(
                                'Tanpa resep obat (konsultasi)',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.orange,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                          ],
                        ),
                        trailing: ElevatedButton(
                          onPressed: () {
                            final hasItems = posProvider.addMedicalRecordToCart(
                              record,
                              invProvider.items,
                            );

                            Navigator.pop(dialogContext);

                            if (hasItems) {
                              ScaffoldMessenger.of(rootContext).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    record.prescribedMedicines.isEmpty
                                        ? 'Tagihan konsultasi berhasil ditarik ke kasir!'
                                        : 'Seluruh obat resep berhasil ditarik ke kasir!',
                                  ),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            } else {
                              ScaffoldMessenger.of(rootContext).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Rekam medis terhubung. Tambahkan jasa konsultasi dari tab Jasa di kasir.',
                                  ),
                                  backgroundColor: Colors.orange,
                                ),
                              );
                            }
                          },
                          child: const Text('TARIK'),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  void _showCartDialog(
    BuildContext context,
    PosProvider posProvider,
    InventoryProvider invProvider,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (bottomSheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(bottomSheetContext).viewInsets.bottom,
            top: 20,
            left: 16,
            right: 16,
          ),
          child: SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(bottomSheetContext).size.height * 0.80,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Detail Keranjang',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const Divider(),
                  if (posProvider.cart.isEmpty &&
                      posProvider.activeMedicalRecordId == null)
                    const Padding(
                      padding: EdgeInsets.all(32.0),
                      child: Text('Keranjang masih kosong.'),
                    )
                  else if (posProvider.cart.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        children: [
                          Icon(
                            Icons.link,
                            size: 40,
                            color: AppTheme.primaryColor.withValues(alpha: 0.8),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Tagihan rekam medis sudah terhubung.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Tambahkan jasa konsultasi dari tab Jasa, lalu bayar.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: posProvider.cart.length,
                        itemBuilder: (context, index) {
                          final item = posProvider.cart[index];

                          return ListTile(
                            title: Text(item.name),
                            subtitle: Text(
                              '${formatRupiah(item.price)} x ${item.qty}',
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () {
                                posProvider.removeFromCart(index);
                                Navigator.pop(bottomSheetContext);
                                _showCartDialog(
                                  context,
                                  posProvider,
                                  invProvider,
                                );
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total Bayar:',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        formatRupiah(posProvider.totalAmount),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.all(16),
                      ),
                      onPressed: posProvider.cart.isEmpty
                          ? null
                          : () async {
                              final total = posProvider.totalAmount;
                              final payment = await PaymentUtils
                                  .showCheckoutPaymentDialog(
                                bottomSheetContext,
                                totalAmount: total,
                              );
                              if (payment == null) return;
                              if (!bottomSheetContext.mounted) return;

                              showDialog(
                                context: bottomSheetContext,
                                barrierDismissible: false,
                                builder: (_) {
                                  return const Center(
                                    child: CircularProgressIndicator(),
                                  );
                                },
                              );

                              final success = await posProvider.checkout(
                                paymentMethod: payment.paymentMethod,
                                paidAmount: payment.paidAmount,
                                customerNote: payment.customerNote,
                              );

                              if (success) {
                                await invProvider.fetchItems();
                              }

                              if (!bottomSheetContext.mounted) return;

                              Navigator.pop(bottomSheetContext);
                              Navigator.pop(bottomSheetContext);

                              if (!context.mounted) return;

                              if (success) {
                                final msg = payment.paidAmount >= total - 0.009
                                    ? 'Pembayaran lunas! Stok barang diperbarui.'
                                    : payment.paidAmount > 0
                                        ? 'Cicilan tercatat. Sisa tagihan ada di tab Piutang.'
                                        : 'Hutang tercatat. Tagihan ada di tab Piutang.';
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(msg),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Pembayaran gagal diproses.'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            },
                      child: const Text(
                        'PROSES PEMBAYARAN',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
            );
          },
        );
      },
    );
  }

  Widget _buildTabButton(String label, int index) {
    final isSelected = _selectedTabIndex == index;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedTabIndex = index;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primaryColor.withOpacity(0.18)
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

  Widget _buildItemList(List<InventoryModel> items, PosProvider posProvider) {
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
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 100),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final isLowStock = item.stock <= 5;

        return GlassCard(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          child: ListTile(
            onTap: () {
              if (item.stock <= 0 && item.category != 'Jasa') {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${item.name} stoknya habis.'),
                    backgroundColor: Colors.red,
                    duration: const Duration(milliseconds: 800),
                  ),
                );
                return;
              }

              posProvider.addToCart(item);

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${item.name} ditambah ke keranjang'),
                  duration: const Duration(milliseconds: 600),
                ),
              );
            },
            leading: CircleAvatar(
              backgroundColor: _getCategoryColor(item.category),
              child: Icon(_getCategoryIcon(item.category), color: Colors.white),
            ),
            title: Text(
              item.name,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            subtitle: Text('${formatRupiah(item.sellingPrice)} / ${item.unit}'),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isLowStock
                    ? Colors.red.withOpacity(0.18)
                    : AppTheme.primaryColor.withOpacity(0.18),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                item.category == 'Jasa' ? 'Jasa' : 'Stok: ${item.stock}',
                style: TextStyle(
                  color: isLowStock
                      ? Colors.red.shade200
                      : AppTheme.primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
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

  @override
  Widget build(BuildContext context) {
    final invProvider = Provider.of<InventoryProvider>(context);
    final posProvider = Provider.of<PosProvider>(context);
    final canUseKasirFeatures = context.canUseKasirFeatures;

    final inventoryItems = invProvider.items;
    final activeItems = _itemsForActiveTab(inventoryItems);

    final body = Stack(
        children: [
          Container(
            decoration: BoxDecoration(gradient: AppTheme.backgroundGradient),
          ),
          invProvider.isLoading
              ? const Center(child: CircularProgressIndicator())
              : Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      if (!widget.embedInHub)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Kasir & Petshop',
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Proses transaksi penjualan',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(0, 8, 0, 8),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _buildTabButton('Semua', 0),
                              const SizedBox(width: 8),
                              _buildTabButton('💊 Obat', 1),
                              const SizedBox(width: 8),
                              _buildTabButton('🍖 Makanan', 2),
                              const SizedBox(width: 8),
                              _buildTabButton('🧸 Aksesoris', 3),
                              const SizedBox(width: 8),
                              _buildTabButton('🔧 Jasa', 4),
                              const SizedBox(width: 8),
                              _buildTabButton('📦 Lainnya', 5),
                            ],
                          ),
                        ),
                      ),
                      GlassCard(
                        margin: const EdgeInsets.only(bottom: 12),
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
                            hintText: 'Cari barang atau kategori...',
                            hintStyle: TextStyle(color: AppTheme.textMuted),
                            prefixIcon: Icon(
                              Icons.search,
                              color: AppTheme.textMuted,
                            ),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? GestureDetector(
                                    onTap: () {
                                      _searchController.clear();
                                      setState(() {
                                        _searchQuery = '';
                                      });
                                    },
                                    child: Icon(
                                      Icons.clear,
                                      color: AppTheme.textMuted,
                                    ),
                                  )
                                : null,
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      Expanded(
                        child: _buildItemList(activeItems, posProvider),
                      ),
                    ],
                  ),
                ),
        ],
      );

    final cartBar = ClipRRect(
      child: GlassContainer(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(18),
        color: AppTheme.glassSurface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total (${posProvider.cart.length} Item)',
                      style: const TextStyle(color: AppTheme.textSecondary),
                    ),
                    Text(
                      formatRupiah(posProvider.totalAmount),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
              if (canUseKasirFeatures) ...[
                IconButton(
                  tooltip: 'Tarik Tagihan',
                  onPressed: () => _showUnpaidMedicalRecords(
                    context,
                    posProvider,
                    invProvider,
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor:
                        AppTheme.primaryColor.withValues(alpha: 0.15),
                    foregroundColor: AppTheme.primaryColor,
                  ),
                  icon: const Icon(Icons.receipt_long),
                ),
                const SizedBox(width: 4),
              ],
              ElevatedButton.icon(
                onPressed: () {
                  _showCartDialog(context, posProvider, invProvider);
                },
                icon: const Icon(Icons.shopping_cart),
                label: const Text('Detail'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Scaffold(
      extendBody: true,
      backgroundColor: AppTheme.backgroundColor,
      body: body,
      bottomNavigationBar: cartBar,
    );
  }
}
