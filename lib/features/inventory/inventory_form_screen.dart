import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/form_selector.dart';
import '../../core/formatters.dart';
import '../../models/inventory_model.dart';
import 'inventory_provider.dart';

class InventoryFormScreen extends StatefulWidget {
  final InventoryModel? item;

  const InventoryFormScreen({super.key, this.item});

  @override
  State<InventoryFormScreen> createState() => _InventoryFormScreenState();
}

class _InventoryFormScreenState extends State<InventoryFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _aliasController;
  late TextEditingController _stockController;
  late TextEditingController _purchasePriceController;
  late TextEditingController _priceController;

  String? _selectedCategory;
  String? _selectedUnit;

  // Daftar pilihan kategori & satuan standar klinik
  final List<String> _categories = [
    'Obat',
    'Makanan',
    'Aksesoris',
    'Jasa',
    'Lainnya',
  ];
  final List<String> _units = [
    'Botol',
    'Strip',
    'Tablet',
    'Kg',
    'Pcs',
    'Sachet',
    'Jasa'
  ];

  bool get _isEditMode => widget.item != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.item?.name ?? '');
    _aliasController = TextEditingController(text: widget.item?.alias ?? '');
    _stockController = TextEditingController(
      text: widget.item?.stock.toString() ?? '',
    );
    _purchasePriceController = TextEditingController(
      text: widget.item != null && widget.item!.purchasePrice > 0
          ? widget.item!.purchasePrice.toStringAsFixed(0)
          : '',
    );
    _priceController = TextEditingController(
      text: widget.item != null && widget.item!.sellingPrice > 0
          ? widget.item!.sellingPrice.toStringAsFixed(0)
          : '',
    );

    _selectedCategory = widget.item?.category;
    _selectedUnit = widget.item?.unit;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _aliasController.dispose();
    _stockController.dispose();
    _purchasePriceController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  void _saveItem() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategory == null || _selectedUnit == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kategori dan Satuan wajib dipilih!')),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    bool success = false;
    final provider = Provider.of<InventoryProvider>(context, listen: false);

    try {
      final itemData = InventoryModel(
        id: widget.item?.id, // ID lama tetap dibawa jika dalam mode edit
        name: _nameController.text,
        alias: _aliasController.text.trim(),
        category: _selectedCategory!,
        unit: _selectedUnit!,
        stock: int.tryParse(_stockController.text) ?? 0,
        purchasePrice: double.tryParse(_purchasePriceController.text) ?? 0.0,
        sellingPrice: double.tryParse(_priceController.text) ?? 0.0,
      );

      if (_isEditMode) {
        success = await provider.updateItem(itemData);
      } else {
        success = await provider.addItem(itemData);
      }
    } catch (e) {
      debugPrint(e.toString());
    } finally {
      if (mounted) {
        Navigator.pop(context); // Tutup loading dialog
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                _isEditMode
                    ? 'Barang berhasil diperbarui!'
                    : 'Barang berhasil ditambahkan!',
              ),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context); // Kembali ke halaman daftar stok
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Terjadi kesalahan sistem.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit Barang' : 'Tambah Barang Baru'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildTextField(
                _nameController,
                'Nama Barang / Obat',
                Icons.inventory,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _aliasController,
                decoration: InputDecoration(
                  labelText: 'Alias Nota (Opsional)',
                  hintText: 'Contoh: Vitamin A, Obat Tetes Mata',
                  helperText:
                      'Nama ini yang muncul di nota pasien, bukan nama asli obat.',
                  prefixIcon: const Icon(Icons.receipt_long),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              SelectorFormField<String>(
                label: 'Kategori Barang',
                prefixIcon: Icons.category,
                placeholder: 'Ketuk untuk memilih kategori',
                initialValue: _selectedCategory,
                validator: (val) => val == null ? 'Wajib pilih kategori' : null,
                displayBuilder: (category) => category,
                onSelect: () => showSelectorBottomSheet<String>(
                  context: context,
                  searchHint: 'Cari kategori...',
                  items: _categories,
                  labelBuilder: (category) => category,
                ),
                onChanged: (category) =>
                    setState(() => _selectedCategory = category),
              ),
              const SizedBox(height: 16),
              SelectorFormField<String>(
                label: 'Satuan Jual',
                prefixIcon: Icons.ad_units,
                placeholder: 'Ketuk untuk memilih satuan',
                initialValue: _selectedUnit,
                validator: (val) => val == null ? 'Wajib pilih satuan' : null,
                displayBuilder: (unit) => unit,
                onSelect: () => showSelectorBottomSheet<String>(
                  context: context,
                  searchHint: 'Cari satuan...',
                  items: _units,
                  labelBuilder: (unit) => unit,
                ),
                onChanged: (unit) => setState(() => _selectedUnit = unit),
              ),
              const SizedBox(height: 16),

              _buildTextField(
                _stockController,
                'Jumlah Stok',
                Icons.unarchive,
                isNumber: true,
              ),
              const SizedBox(height: 24),
              const Text(
                'Harga & Margin Laba',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                'Isi harga beli (modal) dan harga jual untuk melihat margin.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 16),
              _buildTextField(
                _purchasePriceController,
                'Harga Beli / Modal (Rp)',
                Icons.shopping_bag_outlined,
                isNumber: true,
                required: false,
                hint: 'Contoh: 15000',
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              _buildTextField(
                _priceController,
                'Harga Jual (Rp)',
                Icons.payments,
                isNumber: true,
                hint: 'Contoh: 25000',
                onChanged: (_) => setState(() {}),
              ),
              if (_marginPreview != null) ...[
                const SizedBox(height: 12),
                _marginPreview!,
              ],
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _saveItem,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFFD946EF),
                  foregroundColor: Colors.white,
                ),
                child: Text(
                  _isEditMode ? 'SIMPAN PERUBAHAN' : 'TAMBAH KE GUDANG',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget? get _marginPreview {
    final buy = double.tryParse(_purchasePriceController.text);
    final sell = double.tryParse(_priceController.text);
    if (buy == null || sell == null || buy <= 0) return null;

    final margin = sell - buy;
    final percent = (margin / buy) * 100;
    final isPositive = margin >= 0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: (isPositive ? Colors.green : Colors.red).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: (isPositive ? Colors.green : Colors.red).withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isPositive ? Icons.trending_up : Icons.trending_down,
            color: isPositive ? Colors.green : Colors.red,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Margin laba: ${formatRupiah(margin)} (${percent.toStringAsFixed(1)}%)',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: isPositive ? Colors.green.shade700 : Colors.red.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool isNumber = false,
    bool required = true,
    String? hint,
    void Function(String)? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      validator: (value) {
        if (!required) return null;
        return value == null || value.isEmpty ? '$label wajib diisi' : null;
      },
    );
  }
}
