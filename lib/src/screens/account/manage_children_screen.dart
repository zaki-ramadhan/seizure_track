import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/app_user.dart';
import '../../state/app_content_controller.dart';
import '../../state/app_session.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_feedback.dart';
import '../../utils/app_picker_helpers.dart';
import '../../utils/form_validators.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/app_text_fields.dart';
import '../../widgets/content_cards.dart';
import '../../widgets/disease_widgets.dart';

class ManageChildrenScreen extends StatelessWidget {
  const ManageChildrenScreen({super.key});

  static const routeName = '/account/children';

  @override
  Widget build(BuildContext context) {
    final session = AppSessionScope.of(context);
    final children = session.childProfiles;
    final activeChildId = session.activeChildId;

    return AppShell(
      title: 'Data Anak',
      showNotificationAction: false,
      fallbackRoute: '/account',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kelola data anak',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  'Pilih anak aktif untuk menyesuaikan edukasi, notifikasi, dan catatan kejadian.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                AppPrimaryButton(
                  label: 'Tambah Anak',
                  icon: Icons.add_rounded,
                  onPressed: () {
                    _showChildForm(context);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          ...children.map(
            (child) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _ChildCard(
                childProfile: child,
                isActive: child.id == activeChildId,
                onSelect: () => session.selectActiveChild(child.id),
                onEdit: () => _showChildForm(context, child: child),
                onDelete: () => _confirmDelete(context, child),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showChildForm(
    BuildContext context, {
    ChildProfile? child,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ChildFormSheet(child: child),
    );
  }

  Future<void> _confirmDelete(BuildContext context, ChildProfile child) async {
    final session = AppSessionScope.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus data anak'),
        content: Text('Hapus data ${child.name} dari akun ini?'),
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
      ),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    final message = await session.removeChild(child.id);
    if (!context.mounted) {
      return;
    }
    if (message != null) {
      AppFeedback.warning(context, message);
      return;
    }
    AppFeedback.success(context, 'Data anak berhasil dihapus.');
  }
}

class _ChildCard extends StatelessWidget {
  const _ChildCard({
    required this.childProfile,
    required this.isActive,
    required this.onSelect,
    required this.onEdit,
    required this.onDelete,
  });

  final ChildProfile childProfile;
  final bool isActive;
  final VoidCallback onSelect;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final content = AppContentScope.of(context);
    final diseaseLabels = childProfile.diseaseIds
        .map((id) => content.diseaseById(id).name)
        .toList(growable: false);

    return SectionCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  childProfile.name,
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (isActive)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Anak aktif',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${childProfile.gender} • ${childProfile.birthDate}',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: diseaseLabels
                .map(
                  (label) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                )
                .toList(growable: false),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: AppSecondaryButton(
                  label: isActive ? 'Sedang Dipakai' : 'Pilih Anak Ini',
                  onPressed: isActive ? null : onSelect,
                  foregroundColor: AppColors.primary,
                  borderColor: AppColors.primary.withValues(alpha: 0.18),
                  backgroundColor: AppColors.primary.withValues(alpha: 0.04),
                ),
              ),
              const SizedBox(width: 10),
              IconButton(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
                color: AppColors.primary,
              ),
              IconButton(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded),
                color: AppColors.danger,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChildFormSheet extends StatefulWidget {
  const _ChildFormSheet({this.child});

  final ChildProfile? child;

  @override
  State<_ChildFormSheet> createState() => _ChildFormSheetState();
}

class _ChildFormSheetState extends State<_ChildFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _birthDateController = TextEditingController(text: '12 Mei 2021');
  final _allergyController = TextEditingController(text: 'Tidak ada');
  Set<String> _selectedDiseaseIds = {};
  String _gender = 'Perempuan';
  bool _submitted = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final child = widget.child;
    if (child == null) {
      return;
    }
    _nameController.text = child.name;
    _birthDateController.text = child.birthDate;
    _allergyController.text = child.allergyHistory;
    _selectedDiseaseIds = child.diseaseIds.toSet();
    _gender = child.gender;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _birthDateController.dispose();
    _allergyController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final formatter = DateFormat('d MMMM yyyy', 'id_ID');
    DateTime initialDate;
    try {
      initialDate = formatter.parse(_birthDateController.text);
    } catch (_) {
      initialDate = DateTime(2021, 5, 12);
    }
    final picked = await AppPickerHelpers.pickDate(
      context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked == null) {
      return;
    }
    _birthDateController.text = formatter.format(picked);
  }

  Future<void> _submit() async {
    setState(() {
      _submitted = true;
    });
    if (!_formKey.currentState!.validate() || _selectedDiseaseIds.isEmpty) {
      return;
    }
    setState(() {
      _isSubmitting = true;
    });
    final session = AppSessionScope.of(context);
    final message = widget.child == null
        ? await session.addChild(
            name: _nameController.text,
            diseaseIds: _selectedDiseaseIds.toList(growable: false),
            birthDate: _birthDateController.text,
            gender: _gender,
            allergyHistory: _allergyController.text,
          )
        : await session.updateChild(
            childId: widget.child!.id,
            name: _nameController.text,
            diseaseIds: _selectedDiseaseIds.toList(growable: false),
            birthDate: _birthDateController.text,
            gender: _gender,
            allergyHistory: _allergyController.text,
          );
    if (!mounted) {
      return;
    }
    setState(() {
      _isSubmitting = false;
    });
    if (message != null) {
      AppFeedback.error(context, message);
      return;
    }
    AppFeedback.success(
      context,
      widget.child == null
          ? 'Data anak berhasil ditambahkan.'
          : 'Data anak berhasil diperbarui.',
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final content = AppContentScope.of(context);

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
                widget.child == null ? 'Tambah Data Anak' : 'Ubah Data Anak',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 18),
              AppTextField(
                label: 'Nama anak',
                hintText: 'Nama lengkap anak',
                controller: _nameController,
                textInputAction: TextInputAction.next,
                isRequired: true,
                prefixIcon: const Icon(Icons.child_care_outlined),
                validator: (value) =>
                    FormValidators.requiredField(value, label: 'Nama anak'),
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Tanggal lahir',
                hintText: '12 Mei 2021',
                controller: _birthDateController,
                readOnly: true,
                onTap: _pickDate,
                textInputAction: TextInputAction.next,
                isRequired: true,
                prefixIcon: const Icon(Icons.cake_outlined),
                suffixIcon: const Icon(Icons.calendar_today_outlined),
                validator: (value) => FormValidators.requiredField(
                  value,
                  label: 'Tanggal lahir',
                ),
              ),
              const SizedBox(height: 16),
              _GenderField(
                value: _gender,
                onChanged: (value) {
                  if (value == null) {
                    return;
                  }
                  setState(() {
                    _gender = value;
                  });
                },
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Riwayat alergi',
                hintText: 'Tidak ada',
                controller: _allergyController,
                maxLines: 2,
                textInputAction: TextInputAction.next,
                prefixIcon: const Icon(Icons.healing_outlined),
              ),
              const SizedBox(height: 20),
              DiseaseMultiSelect(
                diseases: content.diseases,
                selectedIds: _selectedDiseaseIds,
                isRequired: true,
                onChanged: (value) {
                  setState(() {
                    _selectedDiseaseIds = value;
                  });
                },
              ),
              if (_submitted && _selectedDiseaseIds.isEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Pilih minimal satu penyakit anak.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              AppPrimaryButton(
                label: widget.child == null ? 'Simpan Data Anak' : 'Perbarui Data Anak',
                loadingLabel: 'Menyimpan data anak...',
                isLoading: _isSubmitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GenderField extends StatelessWidget {
  const _GenderField({
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: 'Jenis kelamin',
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
            children: [
              TextSpan(
                text: ' *',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: Colors.red,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: value,
          items: const [
            DropdownMenuItem(value: 'Perempuan', child: Text('Perempuan')),
            DropdownMenuItem(value: 'Laki-laki', child: Text('Laki-laki')),
          ],
          onChanged: onChanged,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.wc_rounded),
          ),
        ),
      ],
    );
  }
}
