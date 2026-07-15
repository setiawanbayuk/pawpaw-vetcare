import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/form_selector.dart';
import '../../core/glass_widgets.dart';
import '../../core/theme.dart';
import '../../models/inventory_model.dart';
import '../../models/medical_record_model.dart';
import '../inventory/inventory_provider.dart';
import 'pet_provider.dart';

class EditMedicalRecordScreen extends StatefulWidget {
  final MedicalRecordModel record;
  final String petName;

  const EditMedicalRecordScreen({
    super.key,
    required this.record,
    required this.petName,
  });

  @override
  State<EditMedicalRecordScreen> createState() => _EditMedicalRecordScreenState();
}

class _EditMedicalRecordScreenState extends State<EditMedicalRecordScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _anamnesisController;
  late final TextEditingController _diagnosisController;
  late final TextEditingController _treatmentController;
  late final TextEditingController _weightController;
  late final TextEditingController _temperatureController;
  final _medicineQtyController = TextEditingController(text: '1');

  InventoryModel? _selectedMedicine;
  late List<PrescribedMedicine> _addedMedicines;

  @override
  void initState() {
    super.initState();
    final record = widget.record;
    _anamnesisController = TextEditingController(text: record.anamnesis);
    _diagnosisController = TextEditingController(text: record.diagnosis);
    _treatmentController = TextEditingController(text: record.treatment);
    _weightController = TextEditingController(text: record.weight.toString());
    _temperatureController =
        TextEditingController(text: record.temperature.toString());
    _addedMedicines = record.prescribedMedicines
        .map(
          (med) => PrescribedMedicine(
            medicineId: med.medicineId,
            name: med.name,
            qty: med.qty,
          ),
        )
        .toList();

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

  int _oldQtyFor(String medicineId) {
    for (final med in widget.record.prescribedMedicines) {
      if (med.medicineId == medicineId) return med.qty;
    }
    return 0;
  }

  bool _validateMedicineStock(InventoryProvider inventoryProvider) {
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

      final oldQty = _oldQtyFor(med.medicineId);
      final netNeeded = med.qty - oldQty;
      if (netNeeded > 0 && item.stock < netNeeded) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Stok ${med.name} tidak mencukupi (butuh +$netNeeded, sisa: ${item.stock})',
            ),
            backgroundColor: Colors.red,
          ),
        );
        return false;
      }
    }
    return true;
  }

  Future<void> _saveRecord() async {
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

    final inventoryProvider =
        Provider.of<InventoryProvider>(context, listen: false);
    if (!_validateMedicineStock(inventoryProvider)) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    var isSuccess = false;

    try {
      final petProvider = Provider.of<PetProvider>(context, listen: false);
      final updatedRecord = MedicalRecordModel(
        id: widget.record.id,
        petId: widget.record.petId,
        checkupDate: widget.record.checkupDate,
        anamnesis: _anamnesisController.text,
        diagnosis: _diagnosisController.text,
        treatment: _treatmentController.text,
        prescribedMedicines: _addedMedicines,
        isVoid: widget.record.isVoid,
        weight: double.tryParse(_weightController.text) ?? 0.0,
        temperature: double.tryParse(_temperatureController.text) ?? 0.0,
        isPaid: widget.record.isPaid,
      );

      isSuccess =
          await petProvider.updateMedicalRecord(widget.record, updatedRecord);
      if (!isSuccess) {
        throw Exception('Gagal memperbarui rekam medis.');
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
            const SnackBar(
              content: Text('Rekam medis berhasil diperbarui'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final inventoryProvider = Provider.of<InventoryProvider>(context);

    return Scaffold(
      appBar: AppBar(title: Text('Edit: ${widget.petName}')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GlassCard(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: AppTheme.primaryColor),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Tanggal pemeriksaan: '
                        '${widget.record.checkupDate.day}/'
                        '${widget.record.checkupDate.month}/'
                        '${widget.record.checkupDate.year}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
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
                  IconButton(
                    icon: const Icon(
                      Icons.add_circle,
                      color: AppTheme.primaryColor,
                      size: 36,
                    ),
                    onPressed: () {
                      if (_selectedMedicine == null) return;
                      final qty =
                          int.tryParse(_medicineQtyController.text) ?? 1;
                      final oldQty = _oldQtyFor(_selectedMedicine!.id!);
                      final netNeeded = qty - oldQty;

                      if (netNeeded > 0 &&
                          _selectedMedicine!.stock < netNeeded) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Stok tidak cukup (butuh +$netNeeded, sisa: ${_selectedMedicine!.stock})',
                            ),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }

                      setState(() {
                        final existingIndex = _addedMedicines.indexWhere(
                          (m) => m.medicineId == _selectedMedicine!.id,
                        );
                        if (existingIndex >= 0) {
                          _addedMedicines[existingIndex] = PrescribedMedicine(
                            medicineId: _selectedMedicine!.id!,
                            name: _selectedMedicine!.name,
                            qty: qty,
                          );
                        } else {
                          _addedMedicines.add(
                            PrescribedMedicine(
                              medicineId: _selectedMedicine!.id!,
                              name: _selectedMedicine!.name,
                              qty: qty,
                            ),
                          );
                        }
                        _selectedMedicine = null;
                        _medicineQtyController.text = '1';
                      });
                    },
                  ),
                ],
              ),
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
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                          ),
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
                child: const Text('SIMPAN PERUBAHAN'),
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
