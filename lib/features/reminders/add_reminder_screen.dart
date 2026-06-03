import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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

  final _types = ['Kontrol', 'Vaksin', 'Obat', 'Grooming', 'Lainnya'];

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
                    GlassCard(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: DropdownButtonFormField<PetModel>(
                        value: _selectedPet,
                        decoration: const InputDecoration(
                          labelText: 'Pilih Pasien',
                          border: InputBorder.none,
                        ),
                        items: petProvider.pets.map((pet) {
                          return DropdownMenuItem(
                            value: pet,
                            child: Text('${pet.petName} (${pet.species})'),
                          );
                        }).toList(),
                        onChanged: (pet) {
                          setState(() {
                            _selectedPet = pet;
                            if (pet != null) {
                              _titleController.text = 'Kontrol ${pet.petName}';
                              _messageController.text =
                                  'Jadwal kontrol untuk ${pet.petName}';
                            }
                          });
                        },
                        validator: (val) =>
                            val == null ? 'Pasien wajib dipilih' : null,
                      ),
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
                  GlassCard(
                    child: DropdownButtonFormField<String>(
                      value: _selectedType,
                      decoration: const InputDecoration(
                        labelText: 'Jenis Pengingat',
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      items: _types
                          .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedType = val);
                      },
                    ),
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
