import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/form_selector.dart';
import '../../models/pet_model.dart';
import '../../models/owner_model.dart';
import 'pet_provider.dart';

class EditPatientScreen extends StatefulWidget {
  final PetModel pet;
  final OwnerModel owner;

  const EditPatientScreen({super.key, required this.pet, required this.owner});

  @override
  State<EditPatientScreen> createState() => _EditPatientScreenState();
}

class _EditPatientScreenState extends State<EditPatientScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  late TextEditingController _ownerNameController;
  late TextEditingController _ownerPhoneController;
  late TextEditingController _ownerAddressController;
  late TextEditingController _petNameController;
  late TextEditingController _speciesController;

  String? _selectedGender;
  DateTime? _selectedBirthDate;

  static const _genderOptions = ['Jantan', 'Betina'];

  Future<String?> _selectGender() {
    return showSelectorBottomSheet<String>(
      context: context,
      searchHint: 'Cari jenis kelamin...',
      items: _genderOptions,
      labelBuilder: (gender) => gender,
    );
  }

  @override
  void initState() {
    super.initState();
    // Mengisi form dengan data lama yang sudah ada
    _ownerNameController = TextEditingController(text: widget.owner.name);
    _ownerPhoneController = TextEditingController(text: widget.owner.phone);
    _ownerAddressController = TextEditingController(text: widget.owner.address);

    _petNameController = TextEditingController(text: widget.pet.petName);
    _speciesController = TextEditingController(text: widget.pet.species);

    // PERBAIKAN: Cek apakah gendernya valid. Jika data lama kosong, jadikan null.
    if (widget.pet.gender == 'Jantan' || widget.pet.gender == 'Betina') {
      _selectedGender = widget.pet.gender;
    } else {
      _selectedGender =
          null; // Akan menyuruh user untuk memilih ulang jika data lamanya kosong
    }

    _selectedBirthDate = widget.pet.birthDate;
  }

  @override
  void dispose() {
    _ownerNameController.dispose();
    _ownerPhoneController.dispose();
    _ownerAddressController.dispose();
    _petNameController.dispose();
    _speciesController.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedBirthDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (pickedDate != null) {
      setState(() => _selectedBirthDate = pickedDate);
    }
  }

  void _updateData() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedBirthDate == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Pilih tanggal lahir!')));
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final provider = Provider.of<PetProvider>(context, listen: false);

      // Siapkan data update
      final updatedOwner = OwnerModel(
        id: widget.owner.id,
        name: _ownerNameController.text,
        phone: _ownerPhoneController.text,
        address: _ownerAddressController.text,
      );

      final updatedPet = PetModel(
        id: widget.pet.id,
        ownerId: widget.pet.ownerId,
        petName: _petNameController.text,
        species: _speciesController.text,
        gender: _selectedGender!,
        birthDate: _selectedBirthDate!,
      );

      // Jalankan update secara paralel agar cepat
      final results = await Future.wait([
        provider.updateOwner(updatedOwner),
        provider.updatePet(updatedPet),
      ]);

      if (mounted) {
        Navigator.pop(context); // Tutup loading
        if (results[0] && results[1]) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Data berhasil diperbarui!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context); // Kembali ke halaman detail
        } else {
          throw Exception('Gagal memperbarui data.');
        }
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Data Pasien')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Ubah Data Pemilik',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              _buildTextField(
                _ownerNameController,
                'Nama Pemilik',
                Icons.person,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                _ownerPhoneController,
                'Nomor HP',
                Icons.phone,
                isNumber: true,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                _ownerAddressController,
                'Alamat Lengkap',
                Icons.home,
                maxLines: 2,
              ),

              const SizedBox(height: 32),
              const Text(
                'Ubah Data Hewan',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              _buildTextField(_petNameController, 'Nama Hewan', Icons.pets),
              const SizedBox(height: 16),
              _buildTextField(
                _speciesController,
                'Spesies/Ras',
                Icons.category,
              ),
              const SizedBox(height: 16),
              SelectorFormField<String>(
                label: 'Jenis Kelamin',
                prefixIcon: Icons.male,
                placeholder: 'Ketuk untuk memilih jenis kelamin',
                initialValue: _selectedGender,
                validator: (val) => val == null ? 'Pilih jenis kelamin' : null,
                displayBuilder: (gender) => gender,
                onSelect: _selectGender,
                onChanged: (gender) => setState(() => _selectedGender = gender),
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: _pickBirthDate,
                borderRadius: BorderRadius.circular(12),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Tanggal Lahir',
                    prefixIcon: const Icon(Icons.calendar_month),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    '${_selectedBirthDate!.day}-${_selectedBirthDate!.month}-${_selectedBirthDate!.year}',
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ),

              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _updateData,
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
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      validator: (val) =>
          val == null || val.isEmpty ? '$label wajib diisi' : null,
    );
  }
}
