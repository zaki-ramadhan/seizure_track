import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';

import '../../data/app_content.dart';
import '../../state/app_content_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/admin_shell.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_dropdown_field.dart';
import '../../widgets/app_text_fields.dart';
import '../../widgets/content_cards.dart';
import '../../widgets/disease_widgets.dart';

class AdminGuidesScreen extends StatelessWidget {
  const AdminGuidesScreen({super.key});

  static const routeName = '/admin/guides';

  @override
  Widget build(BuildContext context) {
    final content = AppContentScope.of(context);
    final steps = content.guideSteps;

    return AdminShell(
      title: 'Panduan Penanganan',
      bottomTab: AdminBottomTab.guides,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          _GuidesHeader(
            onAction: () => _showGuideForm(context),
          ),
          const SizedBox(height: 18),
          Text(
            'Urutan Langkah (${steps.length})',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          ...steps.map(
            (step) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _GuideCard(
                step: step,
                diseaseName: content.diseaseById(step.diseaseId).name,
                onEdit: () => _showGuideForm(context, step: step),
                onDelete: () => _confirmDelete(context, step),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showGuideForm(BuildContext context, {GuideStep? step}) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _GuideFormSheet(step: step),
    );
  }

  Future<void> _confirmDelete(BuildContext context, GuideStep step) async {
    final content = AppContentScope.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus langkah'),
          content: Text('Hapus langkah ${step.number} dari panduan pasien?'),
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

    await content.deleteGuideStep(step.id);
  }
}

class _GuidesHeader extends StatelessWidget {
  const _GuidesHeader({required this.onAction});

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
                      'Susun langkah penanganan',
                      style: Theme.of(
                        context,
                      ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Setiap langkah kini mengikuti penyakit yang dipilih agar panduan di sisi pasien tetap relevan.',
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
            label: 'Tambah Langkah',
            icon: Icons.add_rounded,
            backgroundColor: AppColors.adminPrimary,
            onPressed: onAction,
          ),
        ],
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  const _GuideCard({
    required this.step,
    required this.diseaseName,
    required this.onEdit,
    required this.onDelete,
  });

  final GuideStep step;
  final String diseaseName;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.adminPrimaryDark,
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${step.number}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DiseaseLabelChip(
                      label: diseaseName,
                      color: AppColors.adminPrimary,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      step.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      step.description,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.adminAccent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(step.icon, color: AppColors.adminPrimary, size: 30),
              ),
            ],
          ),
          const SizedBox(height: 16),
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

class _GuideFormSheet extends StatefulWidget {
  const _GuideFormSheet({this.step});

  final GuideStep? step;

  @override
  State<_GuideFormSheet> createState() => _GuideFormSheetState();
}

class _GuideFormSheetState extends State<_GuideFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _numberController = TextEditingController();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _selectedDiseaseId = AppContentDefaults.diseases.first.id;
  String _selectedIconKey = AppIconCatalog.guideOptions.first.key;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final step = widget.step;
    if (step == null) {
      _numberController.text = '1';
      return;
    }
    _selectedDiseaseId = step.diseaseId;
    _numberController.text = '${step.number}';
    _titleController.text = step.title;
    _descriptionController.text = step.description;
    _selectedIconKey = step.iconKey;
  }

  @override
  void dispose() {
    _numberController.dispose();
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
    final step = GuideStep(
      id: widget.step?.id ?? 'guide-${DateTime.now().microsecondsSinceEpoch}',
      diseaseId: _selectedDiseaseId,
      number: int.parse(_numberController.text.trim()),
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      iconKey: _selectedIconKey,
    );
    await content.upsertGuideStep(step);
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
                widget.step == null ? 'Tambah Langkah' : 'Ubah Langkah',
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
                label: 'Nomor urutan',
                hintText: '1',
                controller: _numberController,
                isRequired: true,
                keyboardType: TextInputType.number,
                validator: (value) {
                  final number = int.tryParse((value ?? '').trim());
                  if (number == null || number <= 0) {
                    return 'Nomor urutan harus lebih dari 0.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Judul langkah',
                hintText: 'Masukkan judul langkah',
                controller: _titleController,
                isRequired: true,
                validator: (value) =>
                    (value == null || value.trim().isEmpty)
                    ? 'Judul langkah wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Penjelasan langkah',
                hintText: 'Tuliskan isi panduan',
                controller: _descriptionController,
                maxLines: 3,
                isRequired: true,
                validator: (value) =>
                    (value == null || value.trim().isEmpty)
                    ? 'Penjelasan langkah wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 14),
              AppDropdownField<String>(
                label: 'Ikon langkah',
                isRequired: true,
                value: _selectedIconKey,
                items: AppIconCatalog.guideOptions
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
                    _selectedIconKey = value;
                  });
                },
                validator: (value) => value == null || value.isEmpty
                    ? 'Ikon langkah wajib dipilih.'
                    : null,
              ),
              const SizedBox(height: 20),
              AppPrimaryButton(
                label:
                    widget.step == null ? 'Simpan Langkah' : 'Perbarui Langkah',
                loadingLabel: 'Menyimpan langkah...',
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
