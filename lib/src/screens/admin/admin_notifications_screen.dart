import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../data/app_content.dart';
import '../../state/app_content_controller.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_dialogs.dart';
import '../../utils/app_feedback.dart';
import '../../utils/firebase_error_messages.dart';
import '../../widgets/admin_shell.dart';
import '../../widgets/app_buttons.dart';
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
      title: 'Tips Pasien',
      bottomTab: AdminBottomTab.notifications,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          _ReminderHeader(onAction: () => _showReminderForm(context)),
          const SizedBox(height: 18),
          Text(
            'Daftar Tips (${reminders.length})',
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
        item == null ? 'Tips berhasil ditambahkan.' : 'Tips berhasil diperbarui.',
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context, ReminderItem item) async {
    final content = AppContentScope.of(context);
    final confirmed = await AppDialogs.confirm(
      context,
      title: 'Hapus tips',
      message: 'Hapus "${item.title}" dari daftar tips pasien?',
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
      AppFeedback.success(context, 'Tips berhasil dihapus.');
    } on TimeoutException {
      if (!context.mounted) {
        return;
      }
      AppFeedback.error(
        context,
        'Penghapusan tips memakan waktu terlalu lama. Coba lagi.',
      );
    } on FirebaseException catch (error) {
      if (!context.mounted) {
        return;
      }
      AppFeedback.error(
        context,
        firebaseActionErrorMessage(error, actionLabel: 'menghapus tips'),
      );
    } catch (_) {
      if (!context.mounted) {
        return;
      }
      AppFeedback.error(context, 'Tips belum bisa dihapus. Coba lagi.');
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
          Text(
            'Tips yang tampil ke pasien',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            'Admin sekarang hanya mengelola tips umum. Jadwal kontrol dan konsumsi obat diatur langsung oleh pasien per anak pada halaman catatan kejadian.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          AppPrimaryButton(
            label: 'Tambah Tips',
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
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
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
      timeLabel: 'Baca sekarang',
      typeKey: ReminderTypeCatalog.tip,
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
        'Penyimpanan tips memakan waktu terlalu lama. Coba lagi.',
      );
    } on FirebaseException catch (error) {
      if (!mounted) {
        return;
      }
      AppFeedback.error(
        context,
        firebaseActionErrorMessage(error, actionLabel: 'menyimpan tips'),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      AppFeedback.error(context, 'Tips belum bisa disimpan. Coba lagi.');
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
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
                widget.item == null ? 'Tambah Tips' : 'Ubah Tips',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 18),
              AppTextField(
                label: 'Judul tips',
                hintText: 'Masukkan judul',
                controller: _titleController,
                isRequired: true,
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Judul tips wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Isi singkat',
                hintText: 'Tuliskan isi tips singkat',
                controller: _descriptionController,
                maxLines: 3,
                isRequired: true,
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Isi singkat wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7FAFD),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  'Tips ini akan tampil di halaman notifikasi pasien sebagai informasi yang bisa langsung dibaca.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AppPrimaryButton(
                label: widget.item == null ? 'Simpan Tips' : 'Perbarui Tips',
                loadingLabel: 'Menyimpan tips...',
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
