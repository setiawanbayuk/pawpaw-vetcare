import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/glass_widgets.dart';
import '../../core/theme.dart';
import '../../models/transaction_model.dart';
import 'pos_provider.dart';

class TransactionListScreen extends StatefulWidget {
  const TransactionListScreen({super.key});

  @override
  State<TransactionListScreen> createState() => _TransactionListScreenState();
}

class _TransactionListScreenState extends State<TransactionListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ==========================================
  // FUNGSIONAL UTAMA 1: GENERATE & SHARE VIA WA
  // ==========================================
  Future<void> _shareToWhatsApp(TransactionModel tx) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll57,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: pw.Text(
                  'PAWPAW CLINIC',
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Center(
                child: pw.Text(
                  'Nota Pembayaran Resmi',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ),
              pw.Divider(borderStyle: pw.BorderStyle.dashed),
              pw.Text(
                'Tgl: ${tx.date.day}/${tx.date.month}/${tx.date.year} ${tx.date.hour}:${tx.date.minute}',
                style: const pw.TextStyle(fontSize: 8),
              ),
              pw.Text(
                'ID: ${tx.id ?? "-"}',
                style: const pw.TextStyle(fontSize: 8),
              ),
              pw.Divider(borderStyle: pw.BorderStyle.dashed),
              ...tx.items.map(
                (item) => pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 2),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        item.name,
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                      pw.Text(
                        '${item.qty}x Rp${item.price.toStringAsFixed(0)}',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ],
                  ),
                ),
              ),
              pw.Divider(borderStyle: pw.BorderStyle.dashed),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'TOTAL:',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                  pw.Text(
                    'Rp ${tx.totalAmount.toStringAsFixed(0)}',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
              pw.Divider(borderStyle: pw.BorderStyle.dashed),
              pw.Center(
                child: pw.Text(
                  'Terima Kasih atas Kunjungan Anda',
                  style: pw.TextStyle(
                    fontSize: 8,
                    fontStyle: pw.FontStyle.italic,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    final bytes = await pdf.save();
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'Nota_PawPaw_${tx.id?.substring(0, 5)}.pdf',
    );
  }

  // ==========================================
  // FUNGSIONAL UTAMA 2: CETAK DIRECT TO THERMAL
  // ==========================================
  void _printToThermalPrinter(TransactionModel tx, BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Menghubungkan ke Printer Thermal...'),
        backgroundColor: Colors.teal,
      ),
    );

    _shareToWhatsApp(tx);
  }

  @override
  Widget build(BuildContext context) {
    final posProvider = Provider.of<PosProvider>(context, listen: false);

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Riwayat Transaksi Kasir'),
        centerTitle: true,
        backgroundColor: AppTheme.glassSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: AppTheme.backgroundGradient,
            ),
          ),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('transactions')
                .orderBy('date', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(child: Text('Belum ada transaksi masuk.'));
              }

              final docs = snapshot.data!.docs.where((doc) {
                if (_searchQuery.isEmpty) return true;
                final data = doc.data() as Map<String, dynamic>;
                final tx = TransactionModel.fromMap(data, doc.id);
                final query = _searchQuery.toLowerCase();
                final formattedDate =
                    '${tx.date.day}-${tx.date.month}-${tx.date.year}';
                return tx.id?.toLowerCase().contains(query) == true ||
                    tx.items.any(
                      (item) => item.name.toLowerCase().contains(query),
                    ) ||
                    tx.totalAmount.toString().toLowerCase().contains(query) ||
                    formattedDate.contains(query) ||
                    (tx.relatedMedicalRecordId?.toLowerCase().contains(query) ??
                        false);
              }).toList();

              if (docs.isEmpty) {
                return const Center(
                  child: Text('Tidak ada transaksi sesuai pencarian.'),
                );
              }

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: GlassCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (value) =>
                            setState(() => _searchQuery = value),
                        decoration: InputDecoration(
                          hintText:
                              'Cari transaksi berdasarkan ID, item, atau tanggal...',
                          hintStyle: const TextStyle(color: AppTheme.textMuted),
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
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final data = docs[index].data() as Map<String, dynamic>;
                        final tx = TransactionModel.fromMap(
                          data,
                          docs[index].id,
                        );
                        final isRefunded = tx.isRefunded;
                        final formattedDate =
                            '${tx.date.day}-${tx.date.month}-${tx.date.year}   ${tx.date.hour.toString().padLeft(2, '0')}:${tx.date.minute.toString().padLeft(2, '0')}';

                        return GlassCard(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(0),
                          child: ExpansionTile(
                            tilePadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            leading: CircleAvatar(
                              backgroundColor: isRefunded
                                  ? Colors.red.shade200.withOpacity(0.24)
                                  : AppTheme.accentColor.withOpacity(0.18),
                              child: Icon(
                                isRefunded ? Icons.money_off : Icons.receipt,
                                color: isRefunded
                                    ? Colors.red.shade200
                                    : AppTheme.primaryColor,
                              ),
                            ),
                            title: Row(
                              children: [
                                Text(
                                  'Rp ${tx.totalAmount.toStringAsFixed(0)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                    color: isRefunded
                                        ? AppTheme.textSecondary
                                        : AppTheme.primaryColor,
                                    decoration: isRefunded
                                        ? TextDecoration.lineThrough
                                        : TextDecoration.none,
                                  ),
                                ),
                                const Spacer(),
                                if (isRefunded)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.red.shade200.withOpacity(
                                        0.24,
                                      ),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'REFUND',
                                      style: TextStyle(
                                        color: Colors.redAccent,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  )
                                else if (tx.relatedMedicalRecordId != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.accentColor.withOpacity(
                                        0.18,
                                      ),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'KLINIK',
                                      style: TextStyle(
                                        color: AppTheme.primaryColor,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  )
                                else
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.accentColor.withOpacity(
                                        0.18,
                                      ),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'PETSHOP',
                                      style: TextStyle(
                                        color: AppTheme.primaryColor,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            subtitle: Text(
                              formattedDate,
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            children: [
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                color: isRefunded
                                    ? Colors.red.shade200.withOpacity(0.10)
                                    : Colors.white.withOpacity(0.04),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Rincian Pembelian:',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    ...tx.items.map((item) {
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 4.0,
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                item.name,
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  decoration: isRefunded
                                                      ? TextDecoration
                                                            .lineThrough
                                                      : TextDecoration.none,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              '${item.qty}x  Rp ${item.price.toStringAsFixed(0)}',
                                              style: TextStyle(
                                                color: isRefunded
                                                    ? Colors.grey
                                                    : Colors.black87,
                                                decoration: isRefunded
                                                    ? TextDecoration.lineThrough
                                                    : TextDecoration.none,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                    const Divider(height: 16),
                                    if (!isRefunded) ...[
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceEvenly,
                                        children: [
                                          TextButton.icon(
                                            onPressed: () =>
                                                _printToThermalPrinter(
                                                  tx,
                                                  context,
                                                ),
                                            icon: const Icon(
                                              Icons.print,
                                              color: AppTheme.primaryColor,
                                            ),
                                            label: const Text(
                                              'Cetak Struk',
                                              style: TextStyle(
                                                color: AppTheme.primaryColor,
                                              ),
                                            ),
                                          ),
                                          TextButton.icon(
                                            onPressed: () =>
                                                _shareToWhatsApp(tx),
                                            icon: const Icon(
                                              Icons.share,
                                              color: Colors.green,
                                            ),
                                            label: const Text(
                                              'Kirim WA',
                                              style: TextStyle(
                                                color: Colors.green,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const Divider(height: 16),
                                    ],
                                    if (!isRefunded)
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
                                                    'Refund Transaksi?',
                                                  ),
                                                  content: const Text(
                                                    'Uang akan dianggap kembali, stok barang petshop diretur, dan gembok rekam medis akan dibuka kembali.',
                                                  ),
                                                  actions: [
                                                    TextButton(
                                                      onPressed: () =>
                                                          Navigator.pop(
                                                            context,
                                                          ),
                                                      child: const Text(
                                                        'Batal',
                                                      ),
                                                    ),
                                                    TextButton(
                                                      onPressed: () async {
                                                        Navigator.pop(context);
                                                        bool success =
                                                            await posProvider
                                                                .refundTransaction(
                                                                  tx,
                                                                );
                                                        if (context.mounted &&
                                                            success) {
                                                          ScaffoldMessenger.of(
                                                            context,
                                                          ).showSnackBar(
                                                            const SnackBar(
                                                              content: Text(
                                                                'Refund Berhasil!',
                                                              ),
                                                              backgroundColor:
                                                                  Colors.orange,
                                                            ),
                                                          );
                                                        }
                                                      },
                                                      child: const Text(
                                                        'Ya, Refund',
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
                                              Icons.settings_backup_restore,
                                              color: Colors.red,
                                              size: 18,
                                            ),
                                            label: const Text(
                                              'Refund Nota',
                                              style: TextStyle(
                                                color: Colors.red,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          'ID Transaksi:',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.grey,
                                          ),
                                        ),
                                        Text(
                                          tx.id ?? '-',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: Colors.grey,
                                            fontStyle: FontStyle.italic,
                                          ),
                                        ),
                                      ],
                                    ),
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
              );
            },
          ),
        ],
      ),
    );
  }
}
