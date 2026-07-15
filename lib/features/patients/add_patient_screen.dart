import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/form_selector.dart';
import '../../models/pet_model.dart';
import '../../models/owner_model.dart';
import 'pet_provider.dart';

class AddPatientScreen extends StatefulWidget {
  const AddPatientScreen({super.key});

  @override
  State<AddPatientScreen> createState() => _AddPatientScreenState();
}

class _AddPatientScreenState extends State<AddPatientScreen> {
  final _formKey = GlobalKey<FormState>();

  bool _isNewOwner = true;
  OwnerModel? _selectedOwner;
  String? _selectedGender;
  DateTime? _selectedBirthDate;

  final _ownerNameController = TextEditingController();
  final _ownerPhoneController = TextEditingController();
  final _ownerAddressController = TextEditingController();
  final _petNameController = TextEditingController();
  final _speciesController = TextEditingController();

  static const _genderOptions = ['Jantan', 'Betina'];

  @override
  void dispose() {
    _ownerNameController.dispose();
    _ownerPhoneController.dispose();
    _ownerAddressController.dispose();
    _petNameController.dispose();
    _speciesController.dispose();
    super.dispose();
  }

  Future<OwnerModel?> _selectOwner(PetProvider provider) {
    return showSelectorBottomSheet<OwnerModel>(
      context: context,
      searchHint: 'Cari pemilik...',
      items: provider.owners,
      labelBuilder: (owner) => owner.name,
      subtitleBuilder: (owner) => '${owner.phone} • ${owner.address}',
      filter: (owner, query) {
        return owner.name.toLowerCase().contains(query) ||
            owner.phone.toLowerCase().contains(query) ||
            owner.address.toLowerCase().contains(query);
      },
    );
  }

  Future<String?> _selectGender() {
    return showSelectorBottomSheet<String>(
      context: context,
      searchHint: 'Cari jenis kelamin...',
      items: _genderOptions,
      labelBuilder: (gender) => gender,
    );
  }

  Future<void> _pickBirthDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: Color(0xFFD946EF)),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate != null) {
      setState(() => _selectedBirthDate = pickedDate);
    }
  }

  void _saveData() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedBirthDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih tanggal lahir hewan!')),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    final provider = Provider.of<PetProvider>(context, listen: false);
    bool isSuccess = false;
    String? createdOwnerId;

    try {
      String finalOwnerId = '';

      if (_isNewOwner) {
        final newOwner = OwnerModel(
          name: _ownerNameController.text,
          phone: _ownerPhoneController.text,
          address: _ownerAddressController.text,
        );
        createdOwnerId = await provider.addOwner(newOwner);
        finalOwnerId = createdOwnerId;
      } else {
        if (_selectedOwner?.id == null) {
          throw Exception('Pilih pemilik lama!');
        }
        finalOwnerId = _selectedOwner!.id!;
      }

      final newPet = PetModel(
        ownerId: finalOwnerId,
        petName: _petNameController.text,
        species: _speciesController.text,
        gender: _selectedGender!,
        birthDate: _selectedBirthDate!,
      );

      isSuccess = await provider.addPet(newPet);
      if (!isSuccess) throw Exception('Gagal menyimpan data hewan.');
    } catch (e) {
      if (_isNewOwner &&
          createdOwnerId != null &&
          createdOwnerId.isNotEmpty &&
          !isSuccess) {
        await provider.deleteOwner(createdOwnerId);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e.toString().replaceFirst('Exception: ', ''),
            ),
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
              content: Text('Berhasil!'),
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
    final provider = Provider.of<PetProvider>(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Pasien')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Data Pemilik',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: true,
                    label: Text('Pemilik Baru'),
                    icon: Icon(Icons.person_add),
                  ),
                  ButtonSegment(
                    value: false,
                    label: Text('Pemilik Lama'),
                    icon: Icon(Icons.search),
                  ),
                ],
                selected: {_isNewOwner},
                onSelectionChanged: (newSelection) {
                  setState(() {
                    _isNewOwner = newSelection.first;
                    _selectedOwner = null;
                  });
                },
              ),
              const SizedBox(height: 16),
              if (_isNewOwner) ...[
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
              ] else ...[
                SelectorFormField<OwnerModel>(
                  label: 'Pilih Pemilik',
                  prefixIcon: Icons.people,
                  placeholder: 'Ketuk untuk memilih pemilik',
                  initialValue: _selectedOwner,
                  validator: (val) => val == null ? 'Pilih pemilik!' : null,
                  displayBuilder: (owner) => owner.name,
                  onSelect: () => _selectOwner(provider),
                  onChanged: (owner) => setState(() => _selectedOwner = owner),
                ),
              ],
              const SizedBox(height: 32),
              const Text(
                'Data Hewan',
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
                    errorText: _selectedBirthDate == null
                        ? 'Wajib pilih tanggal'
                        : null,
                  ),
                  child: Text(
                    _selectedBirthDate == null
                        ? 'Klik untuk memilih tanggal'
                        : '${_selectedBirthDate!.day}-${_selectedBirthDate!.month}-${_selectedBirthDate!.year}',
                    style: TextStyle(
                      color: _selectedBirthDate == null
                          ? Colors.grey.shade600
                          : null,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _saveData,
                child: const Text('SIMPAN PASIEN'),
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
