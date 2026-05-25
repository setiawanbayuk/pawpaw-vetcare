import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'pos_provider.dart';
import '../inventory/inventory_provider.dart';
import '../../models/medical_record_model.dart';
import '../../models/inventory_model.dart';

class PosScreen extends StatefulWidget {
  const PosScreen({super.key});

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<InventoryProvider>(context, listen: false).fetchItems();
    });
  }

  // Dialog untuk menarik Rekam Medis yang BELUM LUNAS
  void _showUnpaidMedicalRecords(
    BuildContext context,
    PosProvider posProvider,
    InventoryProvider invProvider,
  ) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Tarik Tagihan Klinik'),
          content: SizedBox(
            width: double.maxFinite,
            height: 300,
            child: FutureBuilder<QuerySnapshot>(
              // Mencari rekam medis yang belum dibayar & belum dibatalkan
              future: FirebaseFirestore.instance
                  .collection('medical_records')
                  .where('isPaid', isEqualTo: false)
                  .where('isVoid', isEqualTo: false)
                  .get(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting)
                  return const Center(child: CircularProgressIndicator());
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty)
                  return const Center(
                    child: Text('Tidak ada tagihan tertunda.'),
                  );

                final records = snapshot.data!.docs;

                return ListView.builder(
                  itemCount: records.length,
                  itemBuilder: (context, index) {
                    final data = records[index].data() as Map<String, dynamic>;
                    final record = MedicalRecordModel.fromMap(
                      data,
                      records[index].id,
                    );

                    return Card(
                      child: ListTile(
                        leading: const Icon(
                          Icons.receipt_long,
                          color: Colors.teal,
                        ),
                        title: Text(
                          'Periksa Tgl: ${record.checkupDate.day}/${record.checkupDate.month}',
                        ),
                        subtitle: Text('Keluhan: ${record.anamnesis}'),
                        trailing: ElevatedButton(
                          onPressed: () {
                            // Kirim record dan seluruh list items dari gudang ke provider
                            posProvider.addMedicalRecordToCart(
                              record,
                              invProvider.items,
                            );
                            Navigator.pop(context);

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Seluruh obat resep berhasil ditarik ke kasir!',
                                ),
                                backgroundColor: Colors.orange,
                              ),
                            );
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
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  // Dialog Keranjang (Muncul saat tombol Bayar ditekan)
  void _showCartDialog(BuildContext context, PosProvider posProvider) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            top: 20,
            left: 16,
            right: 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Detail Keranjang',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const Divider(),
              if (posProvider.cart.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32.0),
                  child: Text('Keranjang masih kosong.'),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  itemCount: posProvider.cart.length,
                  itemBuilder: (context, index) {
                    final item = posProvider.cart[index];
                    return ListTile(
                      title: Text(item.name),
                      subtitle: Text(
                        'Rp ${item.price.toStringAsFixed(0)} x ${item.qty}',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () {
                          posProvider.removeFromCart(index);
                          Navigator.pop(context);
                          _showCartDialog(
                            context,
                            posProvider,
                          ); // Refresh modal
                        },
                      ),
                    );
                  },
                ),
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total Bayar:',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Rp ${posProvider.totalAmount.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(16),
                  ),
                  onPressed: posProvider.cart.isEmpty
                      ? null
                      : () async {
                          showDialog(
                            context: context,
                            barrierDismissible: false,
                            builder: (c) => const Center(
                              child: CircularProgressIndicator(),
                            ),
                          );
                          bool success = await posProvider.checkout();
                          if (context.mounted) {
                            Navigator.pop(context); // Tutup loading
                            Navigator.pop(context); // Tutup modal keranjang
                            if (success) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Pembayaran Berhasil!'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            }
                          }
                        },
                  child: const Text(
                    'PROSES PEMBAYARAN',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final invProvider = Provider.of<InventoryProvider>(context);
    final posProvider = Provider.of<PosProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kasir & Petshop'),
        actions: [
          TextButton.icon(
            onPressed: () =>
                _showUnpaidMedicalRecords(context, posProvider, invProvider),
            icon: const Icon(Icons.receipt_long, color: Colors.white),
            label: const Text(
              'Tarik Tagihan',
              style: TextStyle(color: Colors.white),
            ),
            style: TextButton.styleFrom(
              backgroundColor: Colors.orange.shade600,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: invProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, // 2 Kolom kotak barang
                childAspectRatio: 0.85,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: invProvider.items.length,
              itemBuilder: (context, index) {
                final item = invProvider.items[index];
                return Card(
                  elevation: 2,
                  child: InkWell(
                    onTap: () {
                      posProvider.addToCart(item);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${item.name} ditambah ke keranjang'),
                          duration: const Duration(milliseconds: 500),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            item.category == 'Jasa'
                                ? Icons.medical_services
                                : Icons.inventory_2,
                            size: 40,
                            color: Colors.teal,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            item.name,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Rp ${item.sellingPrice.toStringAsFixed(0)}',
                            style: const TextStyle(
                              color: Colors.orange,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Stok: ${item.stock}',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),

      // AREA KERANJANG BAWAH
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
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
                      style: const TextStyle(color: Colors.grey),
                    ),
                    Text(
                      'Rp ${posProvider.totalAmount.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.teal,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _showCartDialog(context, posProvider),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                ),
                icon: const Icon(Icons.shopping_cart),
                label: const Text(
                  'BAYAR',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
