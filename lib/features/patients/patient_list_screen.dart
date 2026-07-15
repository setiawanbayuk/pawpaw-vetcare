import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/form_selector.dart';
import '../../core/glass_widgets.dart';
import '../../core/search_debounce.dart';
import '../../core/theme.dart';
import '../../models/owner_model.dart';
import '../../models/pet_model.dart';
import '../reminders/reminder_provider.dart';
import 'add_patient_screen.dart';
import 'pet_detail_screen.dart';
import 'pet_provider.dart';

class PatientListScreen extends StatefulWidget {
  final bool embedInHub;
  final VoidCallback? onOpenRemindersTab;

  const PatientListScreen({
    super.key,
    this.embedInHub = false,
    this.onOpenRemindersTab,
  });

  @override
  State<PatientListScreen> createState() => _PatientListScreenState();
}

class _PatientListScreenState extends State<PatientListScreen> {
  String _searchQuery = '';
  final _searchController = TextEditingController();
  final _searchDebouncer = SearchDebouncer();

  @override
  void dispose() {
    _searchDebouncer.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<PetModel> _filterPets(PetProvider provider) {
    if (_searchQuery.isEmpty) {
      return provider.pets;
    }

    final query = _searchQuery.toLowerCase();
    return provider.pets.where((pet) {
      final ownerName = provider.getOwnerName(pet.ownerId).toLowerCase();
      return pet.petName.toLowerCase().contains(query) ||
          pet.species.toLowerCase().contains(query) ||
          ownerName.contains(query);
    }).toList();
  }

  void _showOwnersSheet(PetProvider provider) {
    showSelectorBottomSheet<OwnerModel>(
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

  void _clearSearch() {
    _searchController.clear();
    setState(() => _searchQuery = '');
  }

  Widget _buildSmallStat({
    required String label,
    required String value,
    required IconData icon,
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 16, color: AppTheme.primaryColor),
                    const Spacer(),
                    if (onTap != null)
                      Icon(
                        Icons.arrow_forward_ios,
                        size: 12,
                        color: AppTheme.textMuted.withValues(alpha: 0.8),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final body = Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: AppTheme.backgroundGradient,
            ),
          ),
          Consumer2<PetProvider, ReminderProvider>(
            builder: (context, provider, reminderProvider, child) {
              final filteredPets = _filterPets(provider);

              if (provider.isLoading) {
                return const Center(child: CircularProgressIndicator());
              }

              final totalOwners = provider.owners.length;
              final totalPets = provider.pets.length;
              final followUpCount = reminderProvider.upcomingReminders.length +
                  reminderProvider.overdueReminders.length;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header title
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Daftar Pasien',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Lihat dan kelola data pasien hewan peliharaan',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        _buildSmallStat(
                          label: 'Total Pasien',
                          value: totalPets.toString(),
                          icon: Icons.pets,
                          onTap: _clearSearch,
                        ),
                        const SizedBox(width: 10),
                        _buildSmallStat(
                          label: 'Pemilik',
                          value: totalOwners.toString(),
                          icon: Icons.people,
                          onTap: () => _showOwnersSheet(provider),
                        ),
                        const SizedBox(width: 10),
                        _buildSmallStat(
                          label: 'Follow Up',
                          value: followUpCount.toString(),
                          icon: Icons.event_note,
                          onTap: widget.onOpenRemindersTab,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  // SEARCH BAR
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: GlassCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (value) {
                          _searchDebouncer.run(() {
                            if (mounted) {
                              setState(() => _searchQuery = value);
                            }
                          });
                        },
                        decoration: InputDecoration(
                          hintText: 'Cari nama hewan, spesies, atau pemilik...',
                          hintStyle: const TextStyle(color: AppTheme.textMuted),
                          border: InputBorder.none,
                          prefixIcon: const Icon(
                            Icons.search,
                            color: AppTheme.textMuted,
                          ),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? GestureDetector(
                                  onTap: () {
                                    _searchController.clear();
                                    setState(() {
                                      _searchQuery = '';
                                    });
                                  },
                                  child: const Icon(
                                    Icons.clear,
                                    color: AppTheme.textMuted,
                                  ),
                                )
                              : null,
                        ),
                      ),
                    ),
                  ),

                  // LIST
                  if (filteredPets.isEmpty)
                    Expanded(
                      child: Center(
                        child: GlassCard(
                          margin: const EdgeInsets.symmetric(horizontal: 24),
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _searchQuery.isEmpty
                                    ? Icons.pets
                                    : Icons.search_off,
                                size: 48,
                                color: AppTheme.primaryColor,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _searchQuery.isEmpty
                                    ? 'Belum ada pasien terdaftar'
                                    : 'Pasien tidak ditemukan',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _searchQuery.isEmpty
                                    ? 'Silakan tambah data pasien baru'
                                    : 'Coba gunakan kata kunci lain',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        itemCount: filteredPets.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final pet = filteredPets[index];
                          return Dismissible(
                            key: Key(pet.id ?? index.toString()),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius: BorderRadius.circular(24),
                              ),
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20.0),
                              child: const Icon(
                                Icons.delete,
                                color: Colors.white,
                                size: 30,
                              ),
                            ),
                            confirmDismiss: (direction) async {
                              return await showDialog<bool>(
                                context: context,
                                builder: (BuildContext context) {
                                  return AlertDialog(
                                    title: const Text('Konfirmasi Hapus'),
                                    content: Text(
                                      'Yakin ingin menghapus pasien ${pet.petName} beserta seluruh rekam medisnya?',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.of(context).pop(false),
                                        child: const Text('Batal'),
                                      ),
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.of(context).pop(true),
                                        child: const Text(
                                          'Hapus',
                                          style: TextStyle(color: Colors.red),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              );
                            },
                            onDismissed: (direction) {
                              provider.deletePet(pet.id!);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${pet.petName} berhasil dihapus.',
                                  ),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            },
                            child: GlassCard(
                              padding: const EdgeInsets.all(16),
                              child: ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: CircleAvatar(
                                  backgroundColor: AppTheme.primaryColor
                                      .withOpacity(0.2),
                                  child: const Icon(
                                    Icons.pets,
                                    color: AppTheme.primaryColor,
                                  ),
                                ),
                                title: Text(
                                  pet.petName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${pet.species} • ${pet.gender} • ${pet.displayAge}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Pemilik: ${provider.getOwnerName(pet.ownerId)}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  child: Icon(
                                    Icons.arrow_forward_ios,
                                    size: 16,
                                    color: AppTheme.primaryColor,
                                  ),
                                ),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          PetDetailScreen(pet: pet),
                                    ),
                                  );
                                },
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      );

    if (widget.embedInHub) return body;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: body,
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddPatientScreen()),
          );
        },
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }
}
