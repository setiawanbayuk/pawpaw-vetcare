import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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
  late TextEditingController _stockController;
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
    _stockController = TextEditingController(
      text: widget.item?.stock.toString() ?? '',
    );
    _priceController = TextEditingController(
      text: widget.item?.sellingPrice.toString() ?? '',
    );

    _selectedCategory = widget.item?.category;
    _selectedUnit = widget.item?.unit;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _stockController.dispose();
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
        category: _selectedCategory!,
        unit: _selectedUnit!,
        stock: int.tryParse(_stockController.text) ?? 0,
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

              // Dropdown Kategori
              DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  labelText: 'Kategori Barang',
                  prefixIcon: const Icon(Icons.category),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                value: _selectedCategory,
                items: _categories
                    .map(
                      (cat) => DropdownMenuItem(value: cat, child: Text(cat)),
                    )
                    .toList(),
                onChanged: (val) => setState(() => _selectedCategory = val),
                validator: (val) => val == null ? 'Wajib pilih kategori' : null,
              ),
              const SizedBox(height: 16),

              // Dropdown Satuan
              DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  labelText: 'Satuan Jual',
                  prefixIcon: const Icon(Icons.ad_units),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                value: _selectedUnit,
                items: _units
                    .map(
                      (unit) =>
                          DropdownMenuItem(value: unit, child: Text(unit)),
                    )
                    .toList(),
                onChanged: (val) => setState(() => _selectedUnit = val),
                validator: (val) => val == null ? 'Wajib pilih satuan' : null,
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      _stockController,
                      'Jumlah Stok',
                      Icons.unarchive,
                      isNumber: true,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildTextField(
                      _priceController,
                      'Harga Jual (Rp)',
                      Icons.payments,
                      isNumber: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _saveItem,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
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

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool isNumber = false,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      validator: (value) =>
          value == null || value.isEmpty ? '$label wajib diisi' : null,
    );
  }
}
