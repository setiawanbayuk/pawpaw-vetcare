import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/form_selector.dart';
import '../../core/glass_widgets.dart';
import '../../core/theme.dart';
import '../../models/pet_model.dart';
import '../../models/patient_reminder_model.dart';
import '../patients/pet_provider.dart';
import 'reminder_provider.dart';

class AddReminderScreen extends StatefulWidget {
  final PetModel? preselectedPet;

  const AddReminderScreen({super.key, this.preselectedPet});

  @override
  State<AddReminderScreen> createState() => _AddReminderScreenState();
}

class _AddReminderScreenState extends State<AddReminderScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();

  PetModel? _selectedPet;
  String _selectedType = 'Kontrol';
  DateTime _scheduledDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _scheduledTime = const TimeOfDay(hour: 9, minute: 0);

  static const _types = ['Kontrol', 'Vaksin', 'Obat', 'Grooming', 'Lainnya'];

  @override
  void initState() {
    super.initState();
    _selectedPet = widget.preselectedPet;
    _titleController.text = widget.preselectedPet != null
        ? 'Kontrol ${widget.preselectedPet!.petName}'
        : '';
    _messageController.text = widget.preselectedPet != null
        ? 'Jadwal kontrol untuk ${widget.preselectedPet!.petName}'
        : '';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<PetModel?> _selectPet(PetProvider petProvider) {
    return showSelectorBottomSheet<PetModel>(
      context: context,
      searchHint: 'Cari nama hewan, spesies, atau pemilik...',
      items: petProvider.pets,
      labelBuilder: (pet) => pet.petName,
      subtitleBuilder: (pet) {
        final ownerName = petProvider.getOwnerName(pet.ownerId);
        return '$ownerName • ${pet.species}';
      },
      filter: (pet, query) {
        final ownerName = petProvider.getOwnerName(pet.ownerId).toLowerCase();
        return pet.petName.toLowerCase().contains(query) ||
            pet.species.toLowerCase().contains(query) ||
            ownerName.contains(query);
      },
    );
  }

  Future<String?> _selectType() {
    return showSelectorBottomSheet<String>(
      context: context,
      searchHint: 'Cari jenis pengingat...',
      items: _types,
      labelBuilder: (type) => type,
    );
  }

  void _applyPetDefaults(PetModel pet) {
    _titleController.text = 'Kontrol ${pet.petName}';
    _messageController.text = 'Jadwal kontrol untuk ${pet.petName}';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _scheduledDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
    );
    if (picked != null) {
      setState(() => _scheduledDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _scheduledTime,
    );
    if (picked != null) {
      setState(() => _scheduledTime = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedPet == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih pasien terlebih dahulu')),
      );
      return;
    }

    final petProvider = Provider.of<PetProvider>(context, listen: false);
    final reminderProvider =
        Provider.of<ReminderProvider>(context, listen: false);
    final owner = petProvider.getOwnerById(_selectedPet!.ownerId);

    final scheduledAt = DateTime(
      _scheduledDate.year,
      _scheduledDate.month,
      _scheduledDate.day,
      _scheduledTime.hour,
      _scheduledTime.minute,
    );

    if (!scheduledAt.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Waktu pengingat harus di masa depan'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    final reminder = PatientReminderModel(
      petId: _selectedPet!.id!,
      petName: _selectedPet!.petName,
      ownerName: owner?.name ?? '-',
      title: _titleController.text.trim(),
      message: _messageController.text.trim(),
      scheduledAt: scheduledAt,
      type: _selectedType,
      notificationId: reminderProvider.generateNotificationId(),
    );

    final success = await reminderProvider.addReminder(reminder);

    if (!mounted) return;
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success ? 'Pengingat berhasil dijadwalkan' : 'Gagal menyimpan pengingat',
        ),
        backgroundColor: success ? Colors.green : Colors.red,
      ),
    );

    if (success) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final petProvider = Provider.of<PetProvider>(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Pengingat')),
      backgroundColor: AppTheme.backgroundColor,
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(gradient: AppTheme.backgroundGradient),
          ),
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.preselectedPet == null) ...[
                    SelectorFormField<PetModel>(
                      label: 'Pilih Pasien',
                      prefixIcon: Icons.pets,
                      placeholder: 'Ketuk untuk memilih pasien',
                      initialValue: _selectedPet,
                      validator: (val) => val == null ? 'Pasien wajib dipilih' : null,
                      displayBuilder: (pet) => '${pet.petName} (${pet.species})',
                      onSelect: () => _selectPet(petProvider),
                      onChanged: (pet) {
                        setState(() {
                          _selectedPet = pet;
                          _applyPetDefaults(pet);
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                  ] else ...[
                    SelectorFormField<PetModel>(
                      label: 'Pasien',
                      prefixIcon: Icons.pets,
                      placeholder: widget.preselectedPet!.petName,
                      initialValue: widget.preselectedPet,
                      displayBuilder: (pet) => '${pet.petName} (${pet.species})',
                      onSelect: () async => widget.preselectedPet,
                      enabled: false,
                    ),
                    const SizedBox(height: 16),
                  ],
                  GlassCard(
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _titleController,
                          decoration: const InputDecoration(
                            labelText: 'Judul Pengingat',
                            prefixIcon: Icon(Icons.title),
                          ),
                          validator: (v) =>
                              v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _messageController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Pesan Notifikasi',
                            prefixIcon: Icon(Icons.message_outlined),
                          ),
                          validator: (v) =>
                              v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SelectorFormField<String>(
                    label: 'Jenis Pengingat',
                    prefixIcon: Icons.category_outlined,
                    placeholder: 'Ketuk untuk memilih jenis pengingat',
                    initialValue: _selectedType,
                    displayBuilder: (type) => type,
                    onSelect: _selectType,
                    onChanged: (type) => setState(() => _selectedType = type),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: GlassCard(
                          child: ListTile(
                            leading: const Icon(Icons.calendar_today),
                            title: const Text('Tanggal'),
                            subtitle: Text(
                              '${_scheduledDate.day}/${_scheduledDate.month}/${_scheduledDate.year}',
                            ),
                            onTap: _pickDate,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GlassCard(
                          child: ListTile(
                            leading: const Icon(Icons.access_time),
                            title: const Text('Waktu'),
                            subtitle: Text(_scheduledTime.format(context)),
                            onTap: _pickTime,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _save,
                    child: const Text('JADWALKAN PENGINGAT'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
