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
  late TextEditingController _aliasController;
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
    _aliasController = TextEditingController(text: widget.item?.alias ?? '');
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
    _aliasController.dispose();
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
        alias: _aliasController.text.trim(),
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

              // Dropdown Kategori
              _buildCategoryDropdown(),
              const SizedBox(height: 16),

              // Dropdown Satuan
              _buildUnitDropdown(),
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

  Widget _buildCategoryDropdown() {
    return GestureDetector(
      onTap: () => _showCategoryPicker(),
      child: AbsorbPointer(
        child: TextFormField(
          decoration: InputDecoration(
            labelText: 'Kategori Barang',
            prefixIcon: const Icon(Icons.category),
            suffixIcon: const Icon(Icons.arrow_drop_down),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          validator: (val) =>
              _selectedCategory == null ? 'Wajib pilih kategori' : null,
          controller: TextEditingController(
            text: _selectedCategory ?? '',
          ),
        ),
      ),
    );
  }

  Widget _buildUnitDropdown() {
    return GestureDetector(
      onTap: () => _showUnitPicker(),
      child: AbsorbPointer(
        child: TextFormField(
          decoration: InputDecoration(
            labelText: 'Satuan Jual',
            prefixIcon: const Icon(Icons.ad_units),
            suffixIcon: const Icon(Icons.arrow_drop_down),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          validator: (val) =>
              _selectedUnit == null ? 'Wajib pilih satuan' : null,
          controller: TextEditingController(
            text: _selectedUnit ?? '',
          ),
        ),
      ),
    );
  }

  void _showCategoryPicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Pilih Kategori',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _categories.length,
                separatorBuilder: (_, __) => const Divider(height: 0),
                itemBuilder: (context, index) {
                  final category = _categories[index];
                  return ListTile(
                    title: Text(category),
                    tileColor: _selectedCategory == category
                        ? Color(0xFFD946EF).withOpacity(0.1)
                        : null,
                    onTap: () {
                      setState(() => _selectedCategory = category);
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showUnitPicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Pilih Satuan',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _units.length,
                separatorBuilder: (_, __) => const Divider(height: 0),
                itemBuilder: (context, index) {
                  final unit = _units[index];
                  return ListTile(
                    title: Text(unit),
                    tileColor: _selectedUnit == unit
                        ? Color(0xFFD946EF).withOpacity(0.1)
                        : null,
                    onTap: () {
                      setState(() => _selectedUnit = unit);
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
