import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/app_content.dart';
import '../../state/app_content_controller.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_picker_helpers.dart';
import '../../widgets/admin_shell.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_dropdown_field.dart';
import '../../widgets/app_text_fields.dart';
import '../../widgets/content_cards.dart';
import '../../widgets/disease_widgets.dart';

class AdminNotificationsScreen extends StatelessWidget {
  const AdminNotificationsScreen({super.key});

  static const routeName = '/admin/notifications';

  @override
  Widget build(BuildContext context) {
    final content = AppContentScope.of(context);
    final reminders = content.reminders;

    return AdminShell(
      title: 'Pesan dan Pengingat',
      bottomTab: AdminBottomTab.notifications,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          _ReminderHeader(
            onAction: () => _showReminderForm(context),
          ),
          const SizedBox(height: 18),
          Text(
            'Daftar Pesan (${reminders.length})',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          ...reminders.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _ReminderAdminCard(
                item: item,
                diseaseName: content.diseaseById(item.diseaseId).name,
                onEdit: () => _showReminderForm(context, item: item),
                onDelete: () => _confirmDelete(context, item),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showReminderForm(
    BuildContext context, {
    ReminderItem? item,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ReminderFormSheet(item: item),
    );
  }

  Future<void> _confirmDelete(BuildContext context, ReminderItem item) async {
    final content = AppContentScope.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus pesan'),
          content: Text('Hapus "${item.title}" dari daftar pasien?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    await content.deleteReminder(item.id);
  }
}

class _ReminderHeader extends StatelessWidget {
  const _ReminderHeader({required this.onAction});

  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pesan yang tampil ke pasien',
                      style: Theme.of(
                        context,
                      ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Pesan dan pengingat kini bisa diarahkan ke penyakit tertentu agar tidak tertukar.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          AppPrimaryButton(
            label: 'Tambah Pesan',
            icon: Icons.add_rounded,
            backgroundColor: AppColors.adminPrimary,
            onPressed: onAction,
          ),
        ],
      ),
    );
  }
}

class _ReminderAdminCard extends StatelessWidget {
  const _ReminderAdminCard({
    required this.item,
    required this.diseaseName,
    required this.onEdit,
    required this.onDelete,
  });

  final ReminderItem item;
  final String diseaseName;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DiseaseLabelChip(
            label: diseaseName,
            color: AppColors.adminPrimary,
          ),
          const SizedBox(height: 12),
          ReminderTile(item: item),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: AppSecondaryButton(
                  label: 'Ubah',
                  icon: Icons.edit_outlined,
                  foregroundColor: AppColors.adminPrimary,
                  borderColor: AppColors.adminAccent.withValues(alpha: 0.55),
                  onPressed: onEdit,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppSecondaryButton(
                  label: 'Hapus',
                  icon: Icons.delete_outline_rounded,
                  foregroundColor: AppColors.danger,
                  borderColor: AppColors.danger.withValues(alpha: 0.25),
                  onPressed: onDelete,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReminderFormSheet extends StatefulWidget {
  const _ReminderFormSheet({this.item});

  final ReminderItem? item;

  @override
  State<_ReminderFormSheet> createState() => _ReminderFormSheetState();
}

class _ReminderFormSheetState extends State<_ReminderFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _timeController = TextEditingController();
  String _selectedDiseaseId = AppContentDefaults.diseases.first.id;
  String _statusLabel = 'Info';
  String _iconKey = AppIconCatalog.reminderOptions.first.key;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item == null) {
      return;
    }
    _selectedDiseaseId = item.diseaseId;
    _titleController.text = item.title;
    _descriptionController.text = item.description;
    _timeController.text = item.timeLabel;
    _statusLabel = item.statusLabel;
    _iconKey = item.iconKey;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _timeController.dispose();
    super.dispose();
  }

  Future<void> _pickDateLabel() async {
    final formatter = DateFormat('d MMMM yyyy', 'id_ID');
    final picked = await AppPickerHelpers.pickDate(
      context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null) {
      return;
    }
    _timeController.text = formatter.format(picked);
  }

  Future<void> _pickTimeLabel() async {
    final selected = await AppPickerHelpers.pickTime(
      context,
      initialTime: const TimeOfDay(hour: 10, minute: 0),
    );
    if (selected == null) {
      return;
    }
    final hours = selected.hour.toString().padLeft(2, '0');
    final minutes = selected.minute.toString().padLeft(2, '0');
    _timeController.text = 'Jam $hours:$minutes';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final content = AppContentScope.of(context);
    final reminder = ReminderItem(
      id: widget.item?.id ?? 'reminder-${DateTime.now().microsecondsSinceEpoch}',
      diseaseId: _selectedDiseaseId,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      timeLabel: _timeController.text.trim(),
      statusLabel: _statusLabel,
      iconKey: _iconKey,
    );
    await content.upsertReminder(reminder);
    if (!mounted) {
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final diseases = AppContentScope.of(context).diseases;
    return Container(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.item == null ? 'Tambah Pesan' : 'Ubah Pesan',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 18),
              AppDropdownField<String>(
                label: 'Penyakit terkait',
                isRequired: true,
                value: _selectedDiseaseId,
                items: diseases
                    .map(
                      (disease) => DropdownItem<String>(
                        value: disease.id,
                        child: Row(
                          children: [
                            Icon(disease.icon, color: AppColors.adminPrimary),
                            const SizedBox(width: 10),
                            Text(disease.name),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null) {
                    return;
                  }
                  setState(() {
                    _selectedDiseaseId = value;
                  });
                },
                validator: (value) => value == null || value.isEmpty
                    ? 'Penyakit terkait wajib dipilih.'
                    : null,
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Judul pesan',
                hintText: 'Masukkan judul',
                controller: _titleController,
                isRequired: true,
                validator: (value) =>
                    (value == null || value.trim().isEmpty)
                    ? 'Judul pesan wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Isi singkat',
                hintText: 'Tuliskan isi pesan',
                controller: _descriptionController,
                maxLines: 3,
                isRequired: true,
                validator: (value) =>
                    (value == null || value.trim().isEmpty)
                    ? 'Isi singkat wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Label waktu atau aksi',
                hintText: 'Jam 10:00 / Baca sekarang',
                controller: _timeController,
                isRequired: true,
                validator: (value) =>
                    (value == null || value.trim().isEmpty)
                    ? 'Label waktu atau aksi wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _QuickPickerButton(
                    label: 'Pilih tanggal',
                    icon: Icons.calendar_today_outlined,
                    onPressed: _pickDateLabel,
                  ),
                  _QuickPickerButton(
                    label: 'Pilih jam',
                    icon: Icons.access_time_rounded,
                    onPressed: _pickTimeLabel,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              AppDropdownField<String>(
                label: 'Status pesan',
                isRequired: true,
                value: _statusLabel,
                items: const ['Sudah', 'Belum', 'Info']
                    .map(
                      (status) => DropdownItem<String>(
                        value: status,
                        child: Text(status),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null) {
                    return;
                  }
                  setState(() {
                    _statusLabel = value;
                  });
                },
                validator: (value) => value == null || value.isEmpty
                    ? 'Status pesan wajib dipilih.'
                    : null,
              ),
              const SizedBox(height: 14),
              AppDropdownField<String>(
                label: 'Ikon pesan',
                isRequired: true,
                value: _iconKey,
                items: AppIconCatalog.reminderOptions
                    .map(
                      (option) => DropdownItem<String>(
                        value: option.key,
                        child: Row(
                          children: [
                            Icon(option.icon, color: AppColors.adminPrimary),
                            const SizedBox(width: 10),
                            Text(option.label),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null) {
                    return;
                  }
                  setState(() {
                    _iconKey = value;
                  });
                },
                validator: (value) => value == null || value.isEmpty
                    ? 'Ikon pesan wajib dipilih.'
                    : null,
              ),
              const SizedBox(height: 20),
              AppPrimaryButton(
                label: widget.item == null ? 'Simpan Pesan' : 'Perbarui Pesan',
                loadingLabel: 'Menyimpan pesan...',
                isLoading: _isSubmitting,
                backgroundColor: AppColors.adminPrimary,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickPickerButton extends StatelessWidget {
  const _QuickPickerButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.adminPrimary,
        side: BorderSide(color: AppColors.adminAccent.withValues(alpha: 0.45)),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
