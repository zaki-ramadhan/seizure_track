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

class AdminTopicsScreen extends StatefulWidget {
  const AdminTopicsScreen({super.key});

  static const routeName = '/admin/topics';

  @override
  State<AdminTopicsScreen> createState() => _AdminTopicsScreenState();
}

class _AdminTopicsScreenState extends State<AdminTopicsScreen> {
  final _searchController = TextEditingController();
  Timer? _searchDebounce;
  String _searchQuery = '';

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _handleSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) {
        return;
      }
      final normalized = value.trim().toLowerCase();
      if (_searchQuery == normalized) {
        return;
      }
      setState(() {
        _searchQuery = normalized;
      });
    });
  }

  bool _matchesTopic(EducationTopic topic) {
    if (_searchQuery.isEmpty) {
      return true;
    }

    final haystacks = <String>[topic.tabLabel, topic.title];
    return haystacks.any((item) => item.toLowerCase().contains(_searchQuery));
  }

  @override
  Widget build(BuildContext context) {
    final content = AppContentScope.of(context);
    final topics = content.primaryEducationTopics;
    final filteredTopics = topics.where(_matchesTopic).toList(growable: false);
    final titleCount = _searchQuery.isEmpty
        ? '${topics.length}'
        : '${filteredTopics.length} dari ${topics.length}';

    return AdminShell(
      title: 'Materi Edukasi',
      bottomTab: AdminBottomTab.topics,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          _TopicsHeader(onAction: () => _showTopicForm(context)),
          const SizedBox(height: 18),
          AppTextField(
            label: 'Cari materi',
            hintText: 'Cari kategori atau judul materi disini...',
            controller: _searchController,
            prefixIcon: const Icon(Icons.search_rounded),
            textInputAction: TextInputAction.search,
            onChanged: _handleSearchChanged,
          ),
          const SizedBox(height: 18),
          Text(
            'Daftar Materi ($titleCount)',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          if (filteredTopics.isEmpty)
            const _SearchResultEmptyState(
              title: 'Materi tidak ditemukan',
              description: 'Coba kategori atau judul lain.',
            )
          else
            ...filteredTopics.map(
              (topic) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _TopicCard(
                  topic: topic,
                  onEdit: () => _showTopicForm(context, topic: topic),
                  onDelete: () => _confirmDelete(context, topic),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    EducationTopic topic,
  ) async {
    final content = AppContentScope.of(context);
    final confirmed = await AppDialogs.confirm(
      context,
      title: 'Hapus materi',
      message: 'Hapus materi "${topic.tabLabel}" dari aplikasi pasien?',
      confirmText: 'Hapus',
      danger: true,
    );

    if (confirmed != true) {
      return;
    }

    try {
      await content.deleteEducationTopic(topic.id);
      if (!context.mounted) {
        return;
      }
      AppFeedback.success(context, 'Materi berhasil dihapus.');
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
        firebaseActionErrorMessage(error, actionLabel: 'menghapus materi'),
      );
    } catch (_) {
      if (!context.mounted) {
        return;
      }
      AppFeedback.error(context, 'Materi belum bisa dihapus. Coba lagi.');
    }
  }

  Future<void> _showTopicForm(
    BuildContext context, {
    EducationTopic? topic,
  }) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _TopicFormSheet(topic: topic),
    );
    if (saved == true && context.mounted) {
      AppFeedback.success(
        context,
        topic == null
            ? 'Materi berhasil ditambahkan.'
            : 'Materi berhasil diperbarui.',
      );
    }
  }
}

class _SearchResultEmptyState extends StatelessWidget {
  const _SearchResultEmptyState({
    required this.title,
    required this.description,
  });

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        children: [
          Image.asset(
            'assets/img/empty-state-ui.png',
            width: 170,
            height: 170,
            fit: BoxFit.contain,
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _TopicsHeader extends StatelessWidget {
  const _TopicsHeader({required this.onAction});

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
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Kelola isi edukasi yang tampil untuk pasien kejang demam.',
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
    required this.onEdit,
    required this.onDelete,
  });

  final EducationTopic topic;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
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
              const Spacer(),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                    color: AppColors.adminPrimary,
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    padding: EdgeInsets.zero,
                  ),
                  const SizedBox(width: 2),
                  IconButton(
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline_rounded),
                    color: AppColors.danger,
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            topic.title,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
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
                ...topic.bullets
                    .take(3)
                    .map(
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
  final List<TextEditingController> _bulletControllers = [];
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final topic = widget.topic;
    if (topic == null) {
      _tabLabelController.text = 'Pengertian';
      _bulletControllers.add(TextEditingController());
      return;
    }
    _tabLabelController.text = topic.tabLabel;
    _titleController.text = topic.title;
    _descriptionController.text = topic.description;
    _highlightTitleController.text = topic.highlightTitle;
    final bullets = topic.bullets.isEmpty ? [''] : topic.bullets;
    for (final bullet in bullets) {
      _bulletControllers.add(TextEditingController(text: bullet));
    }
  }

  @override
  void dispose() {
    _tabLabelController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _highlightTitleController.dispose();
    for (final controller in _bulletControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addBulletField() {
    setState(() {
      _bulletControllers.add(TextEditingController());
    });
  }

  void _removeBulletField(int index) {
    if (_bulletControllers.length <= 1) {
      _bulletControllers[index].clear();
      setState(() {});
      return;
    }
    final controller = _bulletControllers.removeAt(index);
    controller.dispose();
    setState(() {});
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final content = AppContentScope.of(context);
    final bullets = _bulletControllers
        .map((controller) => controller.text)
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);

    final topic = EducationTopic(
      id: widget.topic?.id ?? 'topic-${DateTime.now().microsecondsSinceEpoch}',
      tabLabel: _tabLabelController.text.trim(),
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      highlightTitle: _highlightTitleController.text.trim(),
      bullets: bullets,
    );
    try {
      await content.upsertEducationTopic(topic);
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
        firebaseActionErrorMessage(error, actionLabel: 'menyimpan materi'),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      AppFeedback.error(context, 'Materi belum bisa disimpan. Coba lagi.');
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
                widget.topic == null ? 'Tambah Materi' : 'Ubah Materi',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 18),
              AppTextField(
                label: 'Kategori materi',
                hintText: 'Pengertian / Penyebab / Tanda Gejala',
                controller: _tabLabelController,
                isRequired: true,
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Kategori materi wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Judul materi',
                hintText: 'Masukkan judul materi',
                controller: _titleController,
                isRequired: true,
                validator: (value) => (value == null || value.trim().isEmpty)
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
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Deskripsi wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Judul kotak sorotan',
                hintText: 'Contoh: Hal yang perlu diketahui',
                controller: _highlightTitleController,
                isRequired: true,
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Judul kotak sorotan wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        text: 'Poin-poin penting',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        children: [
                          TextSpan(
                            text: ' *',
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  color: Colors.red,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _addBulletField,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Tambah poin'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...List.generate(_bulletControllers.length, (index) {
                final controller = _bulletControllers[index];
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index == _bulletControllers.length - 1 ? 0 : 12,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 20),
                        child: Icon(
                          Icons.circle,
                          size: 8,
                          color: AppColors.adminPrimaryDark.withValues(
                            alpha: 0.8,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AppTextField(
                          label: index == 0
                              ? 'Poin ke-1'
                              : 'Poin ke-${index + 1}',
                          hintText: 'Tuliskan satu poin penting',
                          controller: controller,
                          isRequired: index == 0,
                          validator: (value) {
                            final trimmed = (value ?? '').trim();
                            if (index == 0 && trimmed.isEmpty) {
                              return 'Minimal satu poin wajib diisi.';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(top: 28),
                        child: IconButton(
                          onPressed: () => _removeBulletField(index),
                          icon: const Icon(Icons.remove_circle_outline_rounded),
                          color: AppColors.danger,
                          tooltip: 'Hapus poin',
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(
                            minWidth: 36,
                            minHeight: 36,
                          ),
                          padding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Setiap poin akan tampil sebagai daftar list terpisah.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AppPrimaryButton(
                label: widget.topic == null
                    ? 'Simpan Materi'
                    : 'Perbarui Materi',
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
