import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/glass_widgets.dart';
import '../../core/search_debounce.dart';
import '../../core/theme.dart';
import '../../models/transaction_model.dart';
import 'payment_utils.dart';
import 'pos_provider.dart';

class UnpaidTransactionsScreen extends StatefulWidget {
  final bool embedInHub;

  const UnpaidTransactionsScreen({super.key, this.embedInHub = false});

  @override
  State<UnpaidTransactionsScreen> createState() =>
      _UnpaidTransactionsScreenState();
}

class _UnpaidTransactionsScreenState extends State<UnpaidTransactionsScreen> {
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

  bool _matchesSearch(TransactionModel tx, String query) {
    if (query.isEmpty) return true;
    final q = query.toLowerCase();
    return (tx.id?.toLowerCase().contains(q) ?? false) ||
        (tx.customerNote?.toLowerCase().contains(q) ?? false) ||
        tx.items.any((item) => item.name.toLowerCase().contains(q)) ||
        formatRupiah(tx.balanceDue).toLowerCase().contains(q);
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

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    final success = await posProvider.recordPayment(
      transaction: tx,
      amount: result.amount,
      paymentMethod: result.paymentMethod,
      note: result.note,
    );

    if (!context.mounted) return;
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Pembayaran berhasil dicatat'
              : 'Gagal mencatat pembayaran',
        ),
        backgroundColor: success ? Colors.green : Colors.red,
      ),
    );
  }

  Widget _buildUnpaidCard(
    BuildContext context,
    TransactionModel tx,
    PosProvider posProvider,
  ) {
    final statusColor = PaymentUtils.statusColor(tx.paymentStatus);

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatRupiah(tx.balanceDue),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: statusColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'dari ${formatRupiah(tx.totalAmount)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  tx.paymentStatus.label.toUpperCase(),
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _formatDateTime(tx.date),
            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
          ),
          if (tx.customerNote != null && tx.customerNote!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.person_outline, size: 14, color: AppTheme.textMuted),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    tx.customerNote!,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Text(
            tx.items.map((i) => i.name).take(3).join(', ') +
                (tx.items.length > 3 ? '...' : ''),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13),
          ),
          if (tx.amountPaid > 0) ...[
            const SizedBox(height: 8),
            Text(
              'Sudah dibayar: ${formatRupiah(tx.amountPaid)}',
              style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _payRemaining(context, posProvider, tx),
              icon: const Icon(Icons.payments_outlined, size: 18),
              label: const Text('Bayar Sisa'),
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
        Container(decoration: BoxDecoration(gradient: AppTheme.backgroundGradient)),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!widget.embedInHub)
                const Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Piutang / Belum Lunas',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Daftar tagihan cicilan dan hutang pelanggan',
                        style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                ),
              GlassCard(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    _searchDebouncer.run(() {
                      if (mounted) setState(() => _searchQuery = value.trim());
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Cari nama, ID, atau nominal...',
                    hintStyle: TextStyle(color: AppTheme.textMuted),
                    prefixIcon: Icon(Icons.search, color: AppTheme.textMuted),
                    border: InputBorder.none,
                  ),
                ),
              ),
              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection(TransactionModel.collection)
                      .orderBy('date', descending: true)
                      .limit(300)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(child: Text('Gagal memuat: ${snapshot.error}'));
                    }

                    final unpaid = (snapshot.data?.docs ?? [])
                        .map((doc) => TransactionModel.fromMap(doc.data(), doc.id))
                        .where((tx) => tx.hasOutstanding && _matchesSearch(tx, _searchQuery))
                        .toList();

                    if (unpaid.isEmpty) {
                      return Center(
                        child: GlassCard(
                          margin: const EdgeInsets.symmetric(horizontal: 24),
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_circle_outline,
                                  size: 48, color: Colors.green.shade400),
                              const SizedBox(height: 16),
                              const Text(
                                'Tidak ada piutang',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Semua tagihan sudah lunas',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final totalPiutang =
                        unpaid.fold(0.0, (sum, tx) => sum + tx.balanceDue);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GlassCard(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Icon(Icons.account_balance_wallet_outlined,
                                  color: Colors.orange.shade600),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      formatRupiah(totalPiutang),
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.orange.shade600,
                                      ),
                                    ),
                                    Text(
                                      '${unpaid.length} tagihan belum lunas',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: ListView.builder(
                            itemCount: unpaid.length,
                            itemBuilder: (context, index) {
                              return _buildUnpaidCard(
                                context,
                                unpaid[index],
                                posProvider,
                              );
                            },
                          ),
                        ),
                      ],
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
    return Scaffold(backgroundColor: AppTheme.backgroundColor, body: body);
  }
}
