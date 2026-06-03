import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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

    // Validasi stok obat jika dokter memilih obat
    int qty = int.tryParse(_medicineQtyController.text) ?? 1;
    if (_selectedMedicine != null && _selectedMedicine!.stock < qty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Stok ${_selectedMedicine!.name} tidak mencukupi! (Sisa: ${_selectedMedicine!.stock})',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    bool isSuccess = false;

    try {
      final petProvider = Provider.of<PetProvider>(context, listen: false);
      final inventoryProvider = Provider.of<InventoryProvider>(
        context,
        listen: false,
      );

      // === BAGIAN YANG DIPERBAIKI ===
      // Pastikan medicineId dan medicineQty dikirim ke Model!
      final newRecord = MedicalRecordModel(
        petId: widget.petId,
        checkupDate: DateTime.now(),
        anamnesis: _anamnesisController.text,
        diagnosis: _diagnosisController.text,
        treatment: _treatmentController.text,
        // INI KUNCINYA: Masukkan list obat yang sudah di-add dokter ke keranjang mini
        prescribedMedicines: _addedMedicines,
        weight: double.tryParse(_weightController.text) ?? 0.0,
        temperature: double.tryParse(_temperatureController.text) ?? 0.0,
      );
      // 1. Simpan Rekam Medis
      isSuccess = await petProvider.addMedicalRecord(newRecord);

      // 2. PEMOTONGAN STOK OTOMATIS SAAT TAMBAH
      if (isSuccess && _selectedMedicine != null) {
        _selectedMedicine!.stock -= qty;
        await inventoryProvider.updateItem(_selectedMedicine!);
      }

      if (!isSuccess)
        throw Exception('Gagal menyimpan rekam medis ke database.');
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
    } finally {
      if (mounted) {
        Navigator.pop(context); // Tutup loading
        if (isSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Rekam medis disimpan & Stok terpotong!'),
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
                    child: GestureDetector(
                      onTap: () => _showMedicinePicker(inventoryProvider.medicines),
                      child: AbsorbPointer(
                        child: TextFormField(
                          decoration: InputDecoration(
                            labelText: 'Pilih Obat',
                            suffixIcon: const Icon(Icons.arrow_drop_down),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          controller: TextEditingController(
                            text: _selectedMedicine == null
                                ? ''
                                : '${_selectedMedicine!.name} (Sisa: ${_selectedMedicine!.stock})',
                          ),
                          validator: (_) => null,
                        ),
                      ),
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
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: _addedMedicines.asMap().entries.map((entry) {
                      int idx = entry.key;
                      PrescribedMedicine med = entry.value;
                      return ListTile(
                        dense: true,
                        title: Text(med.name),
                        subtitle: Text('Jumlah: ${med.qty}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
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

  void _showMedicinePicker(List<InventoryModel> medicines) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 16,
            right: 16,
            top: 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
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
                'Pilih Obat',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: medicines.length,
                  separatorBuilder: (_, __) => const Divider(height: 0),
                  itemBuilder: (context, index) {
                    final med = medicines[index];
                    return ListTile(
                      title: Text(med.name),
                      subtitle: Text('Stok: ${med.stock}'),
                      trailing: Text(
                        'Rp ${med.sellingPrice.toStringAsFixed(0)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onTap: () {
                        setState(() {
                          _selectedMedicine = med;
                        });
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }
}
