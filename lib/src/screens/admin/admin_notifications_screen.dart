import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/app_content.dart';
import '../../state/app_content_controller.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_dialogs.dart';
import '../../utils/app_feedback.dart';
import '../../utils/firebase_error_messages.dart';
import '../../utils/app_picker_helpers.dart';
import '../../widgets/admin_shell.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_dropdown_field.dart';
import '../../widgets/app_text_fields.dart';
import '../../widgets/content_cards.dart';

class AdminNotificationsScreen extends StatelessWidget {
  const AdminNotificationsScreen({super.key});

  static const routeName = '/admin/notifications';

  @override
  Widget build(BuildContext context) {
    final content = AppContentScope.of(context);
    final reminders = content.primaryReminders;

    return AdminShell(
      title: 'Pesan dan Pengingat',
      bottomTab: AdminBottomTab.notifications,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          _ReminderHeader(onAction: () => _showReminderForm(context)),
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
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ReminderFormSheet(item: item),
    );
    if (saved == true && context.mounted) {
      AppFeedback.success(
        context,
        item == null
            ? 'Pesan berhasil ditambahkan.'
            : 'Pesan berhasil diperbarui.',
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context, ReminderItem item) async {
    final content = AppContentScope.of(context);
    final confirmed = await AppDialogs.confirm(
      context,
      title: 'Hapus pesan',
      message: 'Hapus "${item.title}" dari daftar pasien?',
      confirmText: 'Hapus',
      danger: true,
    );

    if (confirmed != true) {
      return;
    }

    try {
      await content.deleteReminder(item.id);
      if (!context.mounted) {
        return;
      }
      AppFeedback.success(context, 'Pesan berhasil dihapus.');
    } on TimeoutException {
      if (!context.mounted) {
        return;
      }
      AppFeedback.error(
        context,
        'Penghapusan memakan waktu terlalu lama. Coba lagi.',
      );
    } on FirebaseException catch (error) {
      if (!context.mounted) {
        return;
      }
      AppFeedback.error(
        context,
        firebaseActionErrorMessage(error, actionLabel: 'menghapus pesan'),
      );
    } catch (_) {
      if (!context.mounted) {
        return;
      }
      AppFeedback.error(context, 'Pesan belum bisa dihapus. Coba lagi.');
    }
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
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Atur pesan dan pengingat yang tampil untuk pasien kejang demam.',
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
    required this.onEdit,
    required this.onDelete,
  });

  final ReminderItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
                  verticalPadding: 14,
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
                  verticalPadding: 14,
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
  String _typeKey = ReminderTypeCatalog.tip;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item == null) {
      return;
    }
    _titleController.text = item.title;
    _descriptionController.text = item.description;
    _timeController.text = item.timeLabel;
    _typeKey = item.typeKey;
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
      id:
          widget.item?.id ??
          'reminder-${DateTime.now().microsecondsSinceEpoch}',
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      timeLabel: _effectiveDetailLabel,
      typeKey: _typeKey,
    );
    try {
      await content.upsertReminder(reminder);
      if (!mounted) {
        return;
      }
      Navigator.pop(context, true);
    } on TimeoutException {
      if (!mounted) {
        return;
      }
      AppFeedback.error(
        context,
        'Penyimpanan memakan waktu terlalu lama. Coba lagi.',
      );
    } on FirebaseException catch (error) {
      if (!mounted) {
        return;
      }
      AppFeedback.error(
        context,
        firebaseActionErrorMessage(error, actionLabel: 'menyimpan pesan'),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      AppFeedback.error(context, 'Pesan belum bisa disimpan. Coba lagi.');
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  bool get _needsDate => _typeKey == ReminderTypeCatalog.checkup;
  bool get _isInfoType => _typeKey == ReminderTypeCatalog.tip;

  String get _effectiveDetailLabel =>
      _isInfoType ? 'Baca sekarang' : _timeController.text.trim();

  String get _detailLabel => _needsDate ? 'Tanggal pengingat' : 'Jam pengingat';

  String get _detailHint =>
      _needsDate ? 'Pilih tanggal kontrol' : 'Pilih jam pengingat';

  void _onTypeChanged(String value) {
    if (_typeKey == value) {
      return;
    }
    setState(() {
      _typeKey = value;
      if (_isInfoType) {
        _timeController.text = 'Baca sekarang';
      } else {
        _timeController.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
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
              AppTextField(
                label: 'Judul pesan',
                hintText: 'Masukkan judul',
                controller: _titleController,
                isRequired: true,
                validator: (value) => (value == null || value.trim().isEmpty)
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
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Isi singkat wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 14),
              AppDropdownField<String>(
                label: 'Jenis pesan',
                isRequired: true,
                value: _typeKey,
                items: ReminderTypeCatalog.values
                    .map(
                      (type) => DropdownItem<String>(
                        value: type,
                        child: Text(_typeLabel(type)),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null) {
                    return;
                  }
                  _onTypeChanged(value);
                },
                validator: (value) => value == null || value.isEmpty
                    ? 'Jenis pesan wajib dipilih.'
                    : null,
              ),
              const SizedBox(height: 14),
              if (_isInfoType)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7FAFD),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    'Pesan jenis tips akan tampil sebagai informasi yang bisa langsung dibaca pasien.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                )
              else ...[
                AppTextField(
                  label: _detailLabel,
                  hintText: _detailHint,
                  controller: _timeController,
                  readOnly: true,
                  isRequired: true,
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Silakan pilih ${_needsDate ? 'tanggal' : 'jam'} pengingat.'
                      : null,
                ),
                const SizedBox(height: 10),
                _QuickPickerButton(
                  label: _needsDate ? 'Pilih tanggal' : 'Pilih jam',
                  icon: _needsDate
                      ? Icons.calendar_today_outlined
                      : Icons.access_time_rounded,
                  onPressed: _needsDate ? _pickDateLabel : _pickTimeLabel,
                ),
              ],
              const SizedBox(height: 16),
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

  String _typeLabel(String type) => switch (type) {
    ReminderTypeCatalog.medicine => 'Pengingat obat',
    ReminderTypeCatalog.checkup => 'Jadwal kontrol',
    _ => 'Tips / informasi',
  };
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
