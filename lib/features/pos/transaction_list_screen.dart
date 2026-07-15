import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/glass_widgets.dart';
import '../../core/search_debounce.dart';
import '../../core/theme.dart';
import '../../core/formatters.dart';
import '../../models/transaction_model.dart';
import 'pos_provider.dart';
import 'payment_utils.dart';

class TransactionListScreen extends StatefulWidget {
  final bool embedInHub;

  const TransactionListScreen({super.key, this.embedInHub = false});

  @override
  State<TransactionListScreen> createState() => _TransactionListScreenState();
}

class _TransactionListScreenState extends State<TransactionListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final _searchDebouncer = SearchDebouncer();

  String _searchQuery = '';

  @override
  void dispose() {
    _searchDebouncer.dispose();
    _searchController.dispose();
    super.dispose();
  }

  String _formatDateTime(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day-$month-$year   $hour:$minute';
  }

  String _shortTransactionId(String? id) {
    if (id == null || id.isEmpty) return 'NO_ID';
    return id.length <= 5 ? id : id.substring(0, 5);
  }

  bool _matchesSearch(TransactionModel tx, String query) {
    if (query.isEmpty) return true;

    final normalizedQuery = query.toLowerCase();
    final formattedDate = _formatDateTime(tx.date).toLowerCase();
    final transactionId = tx.id?.toLowerCase() ?? '';
    final relatedMedicalRecordId =
        tx.relatedMedicalRecordId?.toLowerCase() ?? '';

    return transactionId.contains(normalizedQuery) ||
        tx.items.any(
          (item) => item.name.toLowerCase().contains(normalizedQuery),
        ) ||
        tx.totalAmount.toString().contains(normalizedQuery) ||
        formattedDate.contains(normalizedQuery) ||
        relatedMedicalRecordId.contains(normalizedQuery);
  }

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
                'Tgl: ${_formatDateTime(tx.date)}',
                style: const pw.TextStyle(fontSize: 8),
              ),
              pw.Text(
                'Status: ${tx.isRefunded ? 'Refund' : tx.paymentStatus.label}',
                style: const pw.TextStyle(fontSize: 8),
              ),
              if (tx.hasOutstanding)
                pw.Text(
                  'Sisa: ${formatRupiah(tx.balanceDue)}',
                  style: const pw.TextStyle(fontSize: 8),
                ),
              pw.Text(
                'ID: ${tx.id ?? "-"}',
                style: const pw.TextStyle(fontSize: 8),
              ),
              pw.Divider(borderStyle: pw.BorderStyle.dashed),
              ...tx.items.map((item) {
                return pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 2),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Expanded(
                        child: pw.Text(
                          item.nameForReceipt,
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      ),
                      pw.SizedBox(width: 4),
                      pw.Text(
                        '${item.qty}x ${formatRupiah(item.price)}',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ],
                  ),
                );
              }),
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
                    formatRupiah(tx.totalAmount),
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
              if (tx.amountPaid > 0 && tx.hasOutstanding)
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Dibayar:',
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                    pw.Text(
                      formatRupiah(tx.amountPaid),
                      style: const pw.TextStyle(fontSize: 9),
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
      filename: 'Nota_PawPaw_${_shortTransactionId(tx.id)}.pdf',
    );
  }

  void _printToThermalPrinter(TransactionModel tx, BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Menghubungkan ke Printer Thermal...'),
        backgroundColor: Color(0xFFD946EF),
      ),
    );

    _shareToWhatsApp(tx);
  }

  Future<void> _confirmRefund(
    BuildContext context,
    PosProvider posProvider,
    TransactionModel tx,
  ) async {
    final rootContext = context;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Refund Transaksi?'),
          content: const Text(
            'Uang akan dianggap kembali, stok barang petshop diretur, dan gembok rekam medis akan dibuka kembali.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(dialogContext);

                final success = await posProvider.refundTransaction(tx);

                if (!rootContext.mounted) return;

                ScaffoldMessenger.of(rootContext).showSnackBar(
                  SnackBar(
                    content: Text(
                      success ? 'Refund Berhasil!' : 'Refund gagal diproses.',
                    ),
                    backgroundColor: success ? Colors.orange : Colors.red,
                  ),
                );
              },
              child: const Text(
                'Ya, Refund',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatusBadge(TransactionModel tx) {
    if (tx.isRefunded) {
      return _badge('REFUND', Colors.redAccent, Colors.red.shade200.withValues(alpha: 0.24));
    }

    if (tx.hasOutstanding) {
      final color = PaymentUtils.statusColor(tx.paymentStatus);
      return _badge(
        tx.paymentStatus.label.toUpperCase(),
        color,
        color.withValues(alpha: 0.18),
      );
    }

    final hasMedicalRecord = tx.relatedMedicalRecordId != null;
    if (hasMedicalRecord) {
      return _badge('KLINIK', AppTheme.primaryColor, AppTheme.accentColor.withValues(alpha: 0.18));
    }
    return _badge('PETSHOP', AppTheme.primaryColor, AppTheme.accentColor.withValues(alpha: 0.18));
  }

  Widget _badge(String label, Color color, Color backgroundColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Future<void> _payRemaining(
    BuildContext context,
    PosProvider posProvider,
    TransactionModel tx,
  ) async {
    final result = await PaymentUtils.showInstallmentPaymentDialog(
      context,
      transaction: tx,
    );
    if (result == null || !context.mounted) return;

    final success = await posProvider.recordPayment(
      transaction: tx,
      amount: result.amount,
      paymentMethod: result.paymentMethod,
      note: result.note,
    );

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success ? 'Pembayaran berhasil dicatat' : 'Gagal mencatat pembayaran',
        ),
        backgroundColor: success ? Colors.green : Colors.red,
      ),
    );
  }

  Widget _buildTransactionCard(
    BuildContext context,
    TransactionModel tx,
    PosProvider posProvider,
  ) {
    final isRefunded = tx.isRefunded;

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(0),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: isRefunded
              ? Colors.red.shade200.withOpacity(0.24)
              : AppTheme.accentColor.withOpacity(0.18),
          child: Icon(
            isRefunded ? Icons.money_off : Icons.receipt,
            color: isRefunded ? Colors.red.shade200 : AppTheme.primaryColor,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                formatRupiah(tx.totalAmount),
                overflow: TextOverflow.ellipsis,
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
            ),
            const SizedBox(width: 8),
            _buildStatusBadge(tx),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _formatDateTime(tx.date),
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            if (tx.hasOutstanding)
              Text(
                'Dibayar ${formatRupiah(tx.amountPaid)} · Sisa ${formatRupiah(tx.balanceDue)}',
                style: TextStyle(
                  color: PaymentUtils.statusColor(tx.paymentStatus),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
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
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            item.name,
                            style: TextStyle(
                              fontSize: 14,
                              decoration: isRefunded
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${item.qty}x  ${formatRupiah(item.price)}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isRefunded ? Colors.grey : Colors.white,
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
                  if (tx.hasOutstanding) ...[
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            _payRemaining(context, posProvider, tx),
                        icon: const Icon(Icons.payments_outlined, size: 18),
                        label: Text(
                          'Bayar Sisa ${formatRupiah(tx.balanceDue)}',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (tx.payments.isNotEmpty) ...[
                    const Text(
                      'Riwayat Pembayaran:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...tx.payments.map(
                      (payment) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${payment.method} · ${_formatDateTime(payment.date)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            Text(
                              formatRupiah(payment.amount),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Divider(height: 16),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      TextButton.icon(
                        onPressed: () => _printToThermalPrinter(tx, context),
                        icon: Icon(Icons.print, color: AppTheme.primaryColor),
                        label: Text(
                          'Cetak Struk',
                          style: TextStyle(color: AppTheme.primaryColor),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _shareToWhatsApp(tx),
                        icon: const Icon(Icons.share, color: Colors.green),
                        label: const Text(
                          'Kirim WA',
                          style: TextStyle(color: Colors.green),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        onPressed: () =>
                            _confirmRefund(context, posProvider, tx),
                        icon: const Icon(
                          Icons.settings_backup_restore,
                          color: Colors.red,
                          size: 18,
                        ),
                        label: const Text(
                          'Refund Nota',
                          style: TextStyle(color: Colors.red, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Metode Bayar:',
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tx.paymentMethod ?? '-',
                        textAlign: TextAlign.right,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'ID Transaksi:',
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tx.id ?? '-',
                        textAlign: TextAlign.right,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                          fontStyle: FontStyle.italic,
                        ),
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
  }

  @override
  Widget build(BuildContext context) {
    final posProvider = Provider.of<PosProvider>(context, listen: false);

    final body = Stack(
        children: [
          Container(
            decoration: BoxDecoration(gradient: AppTheme.backgroundGradient),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!widget.embedInHub)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Riwayat Transaksi',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Lihat semua riwayat transaksi penjualan',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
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
                          setState(() => _searchQuery = value.trim());
                        }
                      });
                    },
                    decoration: InputDecoration(
                      hintText:
                          'Cari transaksi berdasarkan ID, item, atau tanggal...',
                      hintStyle: TextStyle(color: AppTheme.textMuted),
                      prefixIcon: Icon(Icons.search, color: AppTheme.textMuted),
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
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('transactions')
                        .orderBy('date', descending: true)
                        .limit(200)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (snapshot.hasError) {
                        return Center(
                          child: Text(
                            'Gagal memuat transaksi: ${snapshot.error}',
                            textAlign: TextAlign.center,
                          ),
                        );
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Center(
                          child: GlassCard(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 24,
                              ),
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.warning_amber_rounded,
                                    size: 48,
                                    color: AppTheme.primaryColor,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Belum ada transaksi masuk.',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        );
                      }

                      final docs = snapshot.data!.docs.where((doc) {
                        try {
                          final tx = TransactionModel.fromMap(
                            doc.data(),
                            doc.id,
                          );
                          return _matchesSearch(tx, _searchQuery);
                        } catch (e) {
                          debugPrint(
                            'Lewati transaksi tidak valid ${doc.id}: $e',
                          );
                          return false;
                        }
                      }).toList();

                      if (docs.isEmpty) {
                        return Center(
                          child: GlassCard(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 24,
                              ),
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.search_off,
                                    size: 48,
                                    color: AppTheme.primaryColor,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Transaksi tidak ditemukan',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w500,
                                    ),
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
                        );
                      }

                      return ListView.builder(
                        padding: EdgeInsets.zero,
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final doc = docs[index];
                          try {
                            final tx = TransactionModel.fromMap(
                              doc.data(),
                              doc.id,
                            );
                            return _buildTransactionCard(
                              context,
                              tx,
                              posProvider,
                            );
                          } catch (e) {
                            debugPrint(
                              'Gagal render transaksi ${doc.id}: $e',
                            );
                            return const SizedBox.shrink();
                          }
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      );

    if (widget.embedInHub) return body;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: body,
    );
  }
}
