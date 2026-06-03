import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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
  String? _selectedOwnerId;

  // Controllers Pemilik
  final _ownerNameController = TextEditingController();
  final _ownerPhoneController = TextEditingController();
  final _ownerAddressController = TextEditingController(); // Controller Alamat

  // Controllers & Variabel Hewan
  final _petNameController = TextEditingController();
  final _speciesController = TextEditingController();
  String? _selectedGender; // Variabel Jenis Kelamin
  DateTime? _selectedBirthDate; // Variabel Tanggal Lahir

  @override
  void dispose() {
    _ownerNameController.dispose();
    _ownerPhoneController.dispose();
    _ownerAddressController.dispose();
    _petNameController.dispose();
    _speciesController.dispose();
    super.dispose();
  }

  Future<void> _showOwnerSelector(PetProvider provider) async {
    final selectedId = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        String query = '';
        return StatefulBuilder(
          builder: (context, setModalState) {
            final filteredOwners = provider.owners.where((owner) {
              final lowerQuery = query.toLowerCase();
              return owner.name.toLowerCase().contains(lowerQuery) ||
                  owner.phone.toLowerCase().contains(lowerQuery) ||
                  owner.address.toLowerCase().contains(lowerQuery);
            }).toList();

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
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
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: TextField(
                      autofocus: true,
                      decoration: InputDecoration(
                        hintText: 'Cari pemilik...',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onChanged: (value) {
                        setModalState(() {
                          query = value;
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (filteredOwners.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Text(
                        'Tidak ditemukan. Coba kata kunci lain.',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: filteredOwners.length,
                        separatorBuilder: (_, __) => const Divider(height: 0),
                        itemBuilder: (context, index) {
                          final owner = filteredOwners[index];
                          return ListTile(
                            title: Text(owner.name),
                            subtitle: Text('${owner.phone} • ${owner.address}'),
                            onTap: () => Navigator.of(context).pop(owner.id),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );

    if (selectedId != null) {
      setState(() {
        _selectedOwnerId = selectedId;
      });
    }
  }

  // Fungsi untuk memunculkan kalender (DatePicker)
  Future<void> _pickBirthDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000), // Batas tahun termuda (2000)
      lastDate: DateTime.now(), // Tidak bisa memilih tanggal di masa depan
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
      setState(() {
        _selectedBirthDate = pickedDate;
      });
    }
  }

  void _saveData() async {
    if (!_formKey.currentState!.validate()) return;

    // Validasi tambahan
    if (_selectedGender == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih jenis kelamin hewan!')),
      );
      return;
    }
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

    try {
      String finalOwnerId = '';

      if (_isNewOwner) {
        final newOwner = OwnerModel(
          name: _ownerNameController.text,
          phone: _ownerPhoneController.text,
          address: _ownerAddressController.text,
        );
        final generatedId = await provider.addOwner(newOwner);
        if (generatedId == null)
          throw Exception('Gagal menyimpan data pemilik.');
        finalOwnerId = generatedId;
      } else {
        if (_selectedOwnerId == null) throw Exception('Pilih pemilik lama!');
        finalOwnerId = _selectedOwnerId!;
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
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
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
                onSelectionChanged: (newSelection) =>
                    setState(() => _isNewOwner = newSelection.first),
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
                GestureDetector(
                  onTap: () => _showOwnerSelector(provider),
                  child: AbsorbPointer(
                    child: TextFormField(
                      decoration: InputDecoration(
                        labelText: 'Pilih Pemilik',
                        prefixIcon: const Icon(Icons.people),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        suffixIcon: const Icon(Icons.arrow_drop_down),
                      ),
                      validator: (_) =>
                          _selectedOwnerId == null ? 'Pilih pemilik!' : null,
                      controller: TextEditingController(
                        text: _selectedOwnerId == null
                            ? ''
                            : provider.owners
                                  .firstWhere(
                                    (owner) => owner.id == _selectedOwnerId,
                                    orElse: () => OwnerModel(
                                      name: '',
                                      phone: '',
                                      address: '',
                                    ),
                                  )
                                  .name,
                      ),
                    ),
                  ),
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

              // Dropdown Jenis Kelamin
              DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  labelText: 'Jenis Kelamin',
                  prefixIcon: const Icon(Icons.male),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                value: _selectedGender,
                items: const [
                  DropdownMenuItem(value: 'Jantan', child: Text('Jantan')),
                  DropdownMenuItem(value: 'Betina', child: Text('Betina')),
                ],
                onChanged: (val) => setState(() => _selectedGender = val),
              ),
              const SizedBox(height: 16),

              // DatePicker Tanggal Lahir (Berupa Tombol yang Mirip Text Field)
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
                        : null, // Indikator jika belum diisi
                  ),
                  child: Text(
                    _selectedBirthDate == null
                        ? 'Klik untuk memilih tanggal'
                        : '${_selectedBirthDate!.day}-${_selectedBirthDate!.month}-${_selectedBirthDate!.year}',
                    style: TextStyle(
                      color: _selectedBirthDate == null
                          ? Colors.grey.shade600
                          : Colors.black,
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
