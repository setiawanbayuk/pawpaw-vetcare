import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/formatters.dart';
import '../../core/form_selector.dart';
import '../../core/theme.dart';
import '../../models/transaction_model.dart';

class PaymentUtils {
  static const paymentTypes = ['Tunai', 'QR', 'Transfer'];

  static Future<String?> selectPaymentType(BuildContext context) {
    return showSelectorBottomSheet<String>(
      context: context,
      searchHint: 'Cari metode pembayaran...',
      items: paymentTypes,
      labelBuilder: (type) => type,
    );
  }

  /// Dialog checkout: lunas atau cicilan/hutang.
  static Future<CheckoutPaymentResult?> showCheckoutPaymentDialog(
    BuildContext context, {
    required double totalAmount,
  }) {
    return showDialog<CheckoutPaymentResult>(
      context: context,
      builder: (dialogContext) {
        var isFullPayment = true;
        var paymentMethod = 'Tunai';
        final paidController = TextEditingController(
          text: formatNumberWithDots(totalAmount),
        );
        final noteController = TextEditingController();

        double parsePaid(String raw) {
          final cleaned = raw.replaceAll('.', '').replaceAll(',', '').trim();
          return double.tryParse(cleaned) ?? 0;
        }

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Pembayaran'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total Tagihan'),
                        Text(
                          formatRupiah(totalAmount),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(
                          value: true,
                          label: Text('Lunas'),
                          icon: Icon(Icons.check_circle_outline, size: 16),
                        ),
                        ButtonSegment(
                          value: false,
                          label: Text('Cicilan'),
                          icon: Icon(Icons.payments_outlined, size: 16),
                        ),
                      ],
                      selected: {isFullPayment},
                      onSelectionChanged: (value) {
                        setDialogState(() {
                          isFullPayment = value.first;
                          if (isFullPayment) {
                            paidController.text =
                                formatNumberWithDots(totalAmount);
                          }
                        });
                      },
                    ),
                    if (!isFullPayment) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: paidController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: InputDecoration(
                          labelText: 'Nominal Dibayar Sekarang',
                          hintText: '0 = hutang penuh',
                          prefixText: 'Rp ',
                          helperText:
                              'Sisa: ${formatRupiah(totalAmount - parsePaid(paidController.text))}',
                        ),
                        onChanged: (_) => setDialogState(() {}),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: noteController,
                        decoration: const InputDecoration(
                          labelText: 'Catatan / Nama Pelanggan (opsional)',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Metode Pembayaran'),
                      subtitle: Text(paymentMethod),
                      trailing: const Icon(Icons.arrow_drop_down),
                      onTap: () async {
                        final selected = await selectPaymentType(context);
                        if (selected != null) {
                          setDialogState(() => paymentMethod = selected);
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final paid = isFullPayment
                        ? totalAmount
                        : parsePaid(paidController.text);
                    if (paid < 0 || paid > totalAmount + 0.009) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Nominal pembayaran tidak valid'),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }
                    Navigator.pop(
                      dialogContext,
                      CheckoutPaymentResult(
                        paymentMethod: paymentMethod,
                        paidAmount: paid,
                        customerNote: noteController.text.trim().isEmpty
                            ? null
                            : noteController.text.trim(),
                      ),
                    );
                  },
                  child: const Text('Proses'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// Dialog untuk bayar sisa cicilan/hutang.
  static Future<InstallmentPaymentResult?> showInstallmentPaymentDialog(
    BuildContext context, {
    required TransactionModel transaction,
  }) {
    return showDialog<InstallmentPaymentResult>(
      context: context,
      builder: (dialogContext) {
        var paymentMethod = 'Tunai';
        final paidController = TextEditingController(
          text: formatNumberWithDots(transaction.balanceDue),
        );
        final noteController = TextEditingController();

        double parsePaid(String raw) {
          final cleaned = raw.replaceAll('.', '').replaceAll(',', '').trim();
          return double.tryParse(cleaned) ?? 0;
        }

        return StatefulBuilder(
          builder: (context, setDialogState) {
            final paid = parsePaid(paidController.text);
            final remaining = (transaction.balanceDue - paid).clamp(0, double.infinity);

            return AlertDialog(
              title: const Text('Bayar Sisa Tagihan'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _summaryRow('Total', formatRupiah(transaction.totalAmount)),
                    _summaryRow('Sudah Dibayar', formatRupiah(transaction.amountPaid)),
                    _summaryRow(
                      'Sisa Tagihan',
                      formatRupiah(transaction.balanceDue),
                      highlight: true,
                    ),
                    if (transaction.customerNote != null &&
                        transaction.customerNote!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'Catatan: ${transaction.customerNote}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: paidController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: 'Nominal Dibayar',
                        prefixText: 'Rp ',
                        helperText: paid >= transaction.balanceDue - 0.009
                            ? 'Pelunasan penuh'
                            : 'Sisa setelah bayar: ${formatRupiah(remaining)}',
                      ),
                      onChanged: (_) => setDialogState(() {}),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: noteController,
                      decoration: const InputDecoration(
                        labelText: 'Catatan (opsional)',
                        prefixIcon: Icon(Icons.note_alt_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Metode Pembayaran'),
                      subtitle: Text(paymentMethod),
                      trailing: const Icon(Icons.arrow_drop_down),
                      onTap: () async {
                        final selected = await selectPaymentType(context);
                        if (selected != null) {
                          setDialogState(() => paymentMethod = selected);
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final amount = parsePaid(paidController.text);
                    if (amount <= 0 || amount > transaction.balanceDue + 0.009) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Nominal pembayaran tidak valid'),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }
                    Navigator.pop(
                      dialogContext,
                      InstallmentPaymentResult(
                        amount: amount,
                        paymentMethod: paymentMethod,
                        note: noteController.text.trim().isEmpty
                            ? null
                            : noteController.text.trim(),
                      ),
                    );
                  },
                  child: const Text('Simpan Pembayaran'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  static Widget _summaryRow(
    String label,
    String value, {
    bool highlight = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13)),
          Text(
            value,
            style: TextStyle(
              fontWeight: highlight ? FontWeight.bold : FontWeight.w600,
              color: highlight ? Colors.orange : null,
            ),
          ),
        ],
      ),
    );
  }

  static Color statusColor(PaymentStatus status) {
    return switch (status) {
      PaymentStatus.lunas => Colors.green,
      PaymentStatus.cicilan => Colors.orange,
      PaymentStatus.belumBayar => Colors.redAccent,
    };
  }

  static String statusLabel(TransactionModel tx) {
    if (tx.isRefunded) return 'REFUND';
    return tx.paymentStatus.label.toUpperCase();
  }
}

class CheckoutPaymentResult {
  final String paymentMethod;
  final double paidAmount;
  final String? customerNote;

  const CheckoutPaymentResult({
    required this.paymentMethod,
    required this.paidAmount,
    this.customerNote,
  });
}

class InstallmentPaymentResult {
  final double amount;
  final String paymentMethod;
  final String? note;

  const InstallmentPaymentResult({
    required this.amount,
    required this.paymentMethod,
    this.note,
  });
}
