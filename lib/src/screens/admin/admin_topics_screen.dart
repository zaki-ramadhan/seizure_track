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

class AdminTopicsScreen extends StatelessWidget {
  const AdminTopicsScreen({super.key});

  static const routeName = '/admin/topics';

  @override
  Widget build(BuildContext context) {
    final content = AppContentScope.of(context);
    final topics = content.educationTopics;
    final diseases = content.diseases;

    return AdminShell(
      title: 'Materi Edukasi',
      bottomTab: AdminBottomTab.topics,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          _TopicsHeader(
            diseaseCount: diseases.length,
            onAction: () => _showTopicForm(context),
          ),
          const SizedBox(height: 18),
          Text(
            'Daftar Materi (${topics.length})',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          ...topics.map(
            (topic) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _TopicCard(
                topic: topic,
                diseaseName: content.diseaseById(topic.diseaseId).name,
                onEdit: () => _showTopicForm(context, topic: topic),
                onDelete: () => _confirmDelete(context, topic),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, EducationTopic topic) async {
    final content = AppContentScope.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus materi'),
          content: Text('Hapus materi "${topic.tabLabel}" dari aplikasi pasien?'),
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

    await content.deleteEducationTopic(topic.id);
  }

  Future<void> _showTopicForm(
    BuildContext context, {
    EducationTopic? topic,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _TopicFormSheet(topic: topic),
    );
  }
}

class _TopicsHeader extends StatelessWidget {
  const _TopicsHeader({
    required this.diseaseCount,
    required this.onAction,
  });

  final int diseaseCount;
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
                      'Isi bacaan untuk pasien',
                      style: Theme.of(
                        context,
                      ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Setiap materi terkait ke penyakit tertentu agar isi edukasi tidak bercampur.',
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
          const SizedBox(height: 10),
          DiseaseLabelChip(label: '$diseaseCount penyakit disiapkan'),
          const SizedBox(height: 16),
          AppPrimaryButton(
            label: 'Tambah Materi',
            icon: Icons.add_rounded,
            backgroundColor: AppColors.adminPrimary,
            onPressed: onAction,
          ),
        ],
      ),
    );
  }
}

class _TopicCard extends StatelessWidget {
  const _TopicCard({
    required this.topic,
    required this.diseaseName,
    required this.onEdit,
    required this.onDelete,
  });

  final EducationTopic topic;
  final String diseaseName;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.adminPrimaryDark.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  topic.tabLabel,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppColors.adminPrimaryDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: DiseaseLabelChip(
                    label: diseaseName,
                    color: AppColors.adminPrimary,
                  ),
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
          const SizedBox(height: 10),
          Text(
            topic.title,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            topic.description,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  topic.highlightTitle,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                ...topic.bullets.take(3).map(
                  (bullet) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Icon(
                            Icons.circle,
                            size: 7,
                            color: AppColors.adminPrimaryDark,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            bullet,
                            style: Theme.of(
                              context,
                            ).textTheme.bodyMedium?.copyWith(height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TopicFormSheet extends StatefulWidget {
  const _TopicFormSheet({this.topic});

  final EducationTopic? topic;

  @override
  State<_TopicFormSheet> createState() => _TopicFormSheetState();
}

class _TopicFormSheetState extends State<_TopicFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _tabLabelController = TextEditingController();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _highlightTitleController = TextEditingController();
  final _bulletsController = TextEditingController();
  String _selectedDiseaseId = AppContentDefaults.diseases.first.id;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final topic = widget.topic;
    if (topic == null) {
      _tabLabelController.text = 'Pengertian';
      return;
    }
    _selectedDiseaseId = topic.diseaseId;
    _tabLabelController.text = topic.tabLabel;
    _titleController.text = topic.title;
    _descriptionController.text = topic.description;
    _highlightTitleController.text = topic.highlightTitle;
    _bulletsController.text = topic.bullets.join('\n');
  }

  @override
  void dispose() {
    _tabLabelController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _highlightTitleController.dispose();
    _bulletsController.dispose();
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
    final bullets = _bulletsController.text
        .split('\n')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();

    final topic = EducationTopic(
      id: widget.topic?.id ?? 'topic-${DateTime.now().microsecondsSinceEpoch}',
      diseaseId: _selectedDiseaseId,
      tabLabel: _tabLabelController.text.trim(),
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      highlightTitle: _highlightTitleController.text.trim(),
      bullets: bullets,
    );

    await content.upsertEducationTopic(topic);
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
                widget.topic == null ? 'Tambah Materi' : 'Ubah Materi',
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
                label: 'Nama tab',
                hintText: 'Pengertian / Penyebab / Tanda Gejala',
                controller: _tabLabelController,
                isRequired: true,
                validator: (value) =>
                    (value == null || value.trim().isEmpty)
                    ? 'Nama tab wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Judul materi',
                hintText: 'Masukkan judul materi',
                controller: _titleController,
                isRequired: true,
                validator: (value) =>
                    (value == null || value.trim().isEmpty)
                    ? 'Judul materi wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Deskripsi utama',
                hintText: 'Tuliskan isi singkat materi',
                controller: _descriptionController,
                maxLines: 3,
                isRequired: true,
                validator: (value) =>
                    (value == null || value.trim().isEmpty)
                    ? 'Deskripsi wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Judul kotak sorotan',
                hintText: 'Contoh: Hal yang perlu diketahui',
                controller: _highlightTitleController,
                isRequired: true,
                validator: (value) =>
                    (value == null || value.trim().isEmpty)
                    ? 'Judul kotak sorotan wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Poin-poin penting',
                hintText: 'Satu poin per baris',
                controller: _bulletsController,
                maxLines: 5,
                isRequired: true,
                validator: (value) {
                  final bullets = (value ?? '')
                      .split('\n')
                      .map((item) => item.trim())
                      .where((item) => item.isNotEmpty)
                      .toList();
                  if (bullets.isEmpty) {
                    return 'Minimal satu poin wajib diisi.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              AppPrimaryButton(
                label: widget.topic == null ? 'Simpan Materi' : 'Perbarui Materi',
                loadingLabel: 'Menyimpan materi...',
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
