import 'package:flutter/material.dart';

import '../../data/app_content.dart';
import '../../state/app_content_controller.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_feedback.dart';
import '../../widgets/admin_shell.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_text_fields.dart';
import '../../widgets/content_cards.dart';

class AdminDiseasesScreen extends StatelessWidget {
  const AdminDiseasesScreen({super.key});

  static const routeName = '/admin/diseases';

  @override
  Widget build(BuildContext context) {
    final content = AppContentScope.of(context);
    final diseases = content.diseases;

    return AdminShell(
      title: 'Data Penyakit',
      bottomTab: null,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daftar penyakit yang bisa dipilih pasien',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  'Penyakit yang ditambahkan di sini akan muncul sebagai pilihan pada sisi pasien dan dipakai oleh materi, panduan, serta pesan.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                AppPrimaryButton(
                  label: 'Tambah Penyakit',
                  icon: Icons.add_rounded,
                  backgroundColor: AppColors.adminPrimary,
                  onPressed: () => _showDiseaseForm(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Daftar Penyakit (${diseases.length})',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          ...diseases.map(
            (disease) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _DiseaseCard(
                disease: disease,
                onEdit: () => _showDiseaseForm(context, disease: disease),
                onDelete: () => _confirmDelete(context, disease),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showDiseaseForm(
    BuildContext context, {
    DiseaseProfile? disease,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _DiseaseFormSheet(disease: disease),
    );
  }

  Future<void> _confirmDelete(BuildContext context, DiseaseProfile disease) async {
    final content = AppContentScope.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus penyakit'),
          content: Text(
            'Hapus "${disease.name}" beserta materi, panduan, dan pesan yang terkait?',
          ),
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

    final deleted = await content.deleteDisease(disease.id);
    if (!context.mounted || deleted) {
      return;
    }
    AppFeedback.warning(context, 'Minimal satu penyakit harus tetap tersedia.');
  }
}

class _DiseaseCard extends StatelessWidget {
  const _DiseaseCard({
    required this.disease,
    required this.onEdit,
    required this.onDelete,
  });

  final DiseaseProfile disease;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.adminAccent.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(disease.icon, color: AppColors.adminPrimary, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  disease.name,
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  disease.subtitle,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined),
            color: AppColors.adminPrimary,
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded),
            color: AppColors.danger,
          ),
        ],
      ),
    );
  }
}

class _DiseaseFormSheet extends StatefulWidget {
  const _DiseaseFormSheet({this.disease});

  final DiseaseProfile? disease;

  @override
  State<_DiseaseFormSheet> createState() => _DiseaseFormSheetState();
}

class _DiseaseFormSheetState extends State<_DiseaseFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _subtitleController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final disease = widget.disease;
    if (disease == null) {
      return;
    }
    _nameController.text = disease.name;
    _subtitleController.text = disease.subtitle;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _subtitleController.dispose();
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
    final slugBase = _nameController.text.trim().toLowerCase().replaceAll(' ', '-');
    await content.upsertDisease(
      DiseaseProfile(
        id: widget.disease?.id ?? '$slugBase-${DateTime.now().millisecondsSinceEpoch}',
        name: _nameController.text.trim(),
        subtitle: _subtitleController.text.trim(),
        iconKey:
            widget.disease?.iconKey ??
            AppIconCatalog.defaultDiseaseIconKeyForName(
              _nameController.text.trim(),
            ),
      ),
    );
    if (!mounted) {
      return;
    }
    Navigator.pop(context);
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
                widget.disease == null ? 'Tambah Penyakit' : 'Ubah Penyakit',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 18),
              AppTextField(
                label: 'Nama penyakit',
                controller: _nameController,
                hintText: 'Misal: Kejang Demam',
                isRequired: true,
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Nama penyakit wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Deskripsi singkat',
                controller: _subtitleController,
                hintText: 'Penjelasan pendek untuk pasien',
                maxLines: 3,
                isRequired: true,
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Deskripsi singkat wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 20),
              AppPrimaryButton(
                label:
                    widget.disease == null ? 'Simpan Penyakit' : 'Perbarui Penyakit',
                loadingLabel: 'Menyimpan penyakit...',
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
