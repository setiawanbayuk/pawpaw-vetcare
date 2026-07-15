import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/form_selector.dart';
import '../../core/glass_widgets.dart';
import '../../core/theme.dart';
import '../../models/medical_record_model.dart';
import '../../models/inventory_model.dart';
import 'pet_provider.dart';
import '../inventory/inventory_provider.dart'; // IMPORT INVENTORY PROVIDER

class AddMedicalRecordScreen extends StatefulWidget {
  final String petId;
  final String petName;

  const AddMedicalRecordScreen({
    super.key,
    required this.petId,
    required this.petName,
  });

  @override
  State<AddMedicalRecordScreen> createState() => _AddMedicalRecordScreenState();
}

class _AddMedicalRecordScreenState extends State<AddMedicalRecordScreen> {
  final _formKey = GlobalKey<FormState>();

  final _anamnesisController = TextEditingController();
  final _diagnosisController = TextEditingController();
  final _treatmentController = TextEditingController();
  final _weightController = TextEditingController();
  final _temperatureController = TextEditingController();
  final _medicineQtyController = TextEditingController(
    text: '1',
  ); // Default qty 1

  InventoryModel? _selectedMedicine; // Variabel penyimpan obat yang dipilih
  List<PrescribedMedicine> _addedMedicines = [];

  Future<InventoryModel?> _selectMedicine(List<InventoryModel> medicines) {
    return showSelectorBottomSheet<InventoryModel>(
      context: context,
      searchHint: 'Cari nama obat...',
      items: medicines,
      labelBuilder: (med) => med.name,
      subtitleBuilder: (med) =>
          'Stok: ${med.stock} • Rp ${med.sellingPrice.toStringAsFixed(0)}',
      filter: (med, query) {
        return med.name.toLowerCase().contains(query) ||
            med.alias.toLowerCase().contains(query);
      },
    );
  }

  @override
  void initState() {
    super.initState();
    // Pastikan data obat termuat saat halaman ini dibuka
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<InventoryProvider>(context, listen: false).fetchItems();
    });
  }

  @override
  void dispose() {
    _anamnesisController.dispose();
    _diagnosisController.dispose();
    _treatmentController.dispose();
    _weightController.dispose();
    _temperatureController.dispose();
    _medicineQtyController.dispose();
    super.dispose();
  }

  void _saveRecord() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedMedicine != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Obat belum ditambahkan ke daftar. Ketuk tombol + terlebih dahulu.',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final inventoryProvider = Provider.of<InventoryProvider>(
      context,
      listen: false,
    );
    if (!_validateAddedMedicineStock(inventoryProvider)) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    bool isSuccess = false;

    try {
      final petProvider = Provider.of<PetProvider>(context, listen: false);

      final newRecord = MedicalRecordModel(
        petId: widget.petId,
        checkupDate: DateTime.now(),
        anamnesis: _anamnesisController.text,
        diagnosis: _diagnosisController.text,
        treatment: _treatmentController.text,
        prescribedMedicines: _addedMedicines,
        weight: double.tryParse(_weightController.text) ?? 0.0,
        temperature: double.tryParse(_temperatureController.text) ?? 0.0,
      );

      isSuccess = await petProvider.addMedicalRecord(newRecord);
      if (!isSuccess) {
        throw Exception('Gagal menyimpan rekam medis ke database.');
      }

      await inventoryProvider.fetchItems(force: true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        Navigator.pop(context);
        if (isSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                _addedMedicines.isEmpty
                    ? 'Rekam medis berhasil disimpan'
                    : 'Rekam medis disimpan & stok terpotong',
              ),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
        }
      }
    }
  }

  bool _validateAddedMedicineStock(InventoryProvider inventoryProvider) {
    for (final med in _addedMedicines) {
      InventoryModel? item;
      for (final candidate in inventoryProvider.medicines) {
        if (candidate.id == med.medicineId) {
          item = candidate;
          break;
        }
      }

      if (item == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Obat ${med.name} tidak ditemukan di gudang'),
            backgroundColor: Colors.red,
          ),
        );
        return false;
      }

      if (item.stock < med.qty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Stok ${med.name} tidak mencukupi (sisa: ${item.stock})',
            ),
            backgroundColor: Colors.red,
          ),
        );
        return false;
      }
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final inventoryProvider = Provider.of<InventoryProvider>(context);

    return Scaffold(
      appBar: AppBar(title: Text('Periksa: ${widget.petName}')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Kondisi Fisik',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      _weightController,
                      'Berat (Kg)',
                      Icons.monitor_weight,
                      isNumber: true,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildTextField(
                      _temperatureController,
                      'Suhu (°C)',
                      Icons.thermostat,
                      isNumber: true,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 32),
              const Text(
                'Pemeriksaan Medis',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              _buildTextField(
                _anamnesisController,
                'Anamnesa',
                Icons.chat_bubble_outline,
                minLines: 3,
                maxLines: null,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                _diagnosisController,
                'Diagnosa',
                Icons.sick,
                minLines: 3,
                maxLines: null,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                _treatmentController,
                'Tindakan',
                Icons.healing,
                minLines: 3,
                maxLines: null,
              ),

              const SizedBox(height: 32),
              const Text(
                'Resep Obat (Opsional)',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              // --- DROPDOWN INVENTORY OBAT ---
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: SelectorFormField<InventoryModel>(
                      key: ValueKey(_selectedMedicine?.id ?? 'empty'),
                      label: 'Pilih Obat',
                      prefixIcon: Icons.medication,
                      placeholder: 'Ketuk untuk memilih obat',
                      initialValue: _selectedMedicine,
                      displayBuilder: (med) =>
                          '${med.name} (Sisa: ${med.stock})',
                      onSelect: () =>
                          _selectMedicine(inventoryProvider.medicines),
                      onChanged: (med) =>
                          setState(() => _selectedMedicine = med),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 1,
                    child: TextFormField(
                      controller: _medicineQtyController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Qty',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // TOMBOL TAMBAH KE LIST
                  IconButton(
                    icon: const Icon(
                      Icons.add_circle,
                      color: Color(0xFFD946EF),
                      size: 36,
                    ),
                    onPressed: () {
                      if (_selectedMedicine == null) return;
                      int qty = int.tryParse(_medicineQtyController.text) ?? 1;

                      if (_selectedMedicine!.stock < qty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Stok tidak cukup!'),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }

                      setState(() {
                        _addedMedicines.add(
                          PrescribedMedicine(
                            medicineId: _selectedMedicine!.id!,
                            name: _selectedMedicine!.name,
                            qty: qty,
                          ),
                        );
                        _selectedMedicine = null; // Reset form
                        _medicineQtyController.text = '1';
                      });
                    },
                  ),
                ],
              ),

              // MENAMPILKAN DAFTAR OBAT YANG SUDAH DIPILIH
              if (_addedMedicines.isNotEmpty) ...[
                const SizedBox(height: 16),
                GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: _addedMedicines.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final med = entry.value;
                      return ListTile(
                        dense: true,
                        title: Text(
                          med.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          'Jumlah: ${med.qty}',
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () =>
                              setState(() => _addedMedicines.removeAt(idx)),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],

              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _saveRecord,
                child: const Text('SIMPAN REKAM MEDIS'),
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
    int? maxLines = 1,
    int? minLines,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: isNumber
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.multiline,
      maxLines: maxLines,
      minLines: minLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        alignLabelWithHint: true,
      ),
      validator: (value) =>
          value == null || value.isEmpty ? '$label wajib diisi' : null,
    );
  }
}
