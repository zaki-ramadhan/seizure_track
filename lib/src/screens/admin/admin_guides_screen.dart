import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';

import '../../data/app_content.dart';
import '../../state/app_content_controller.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_dialogs.dart';
import '../../utils/app_feedback.dart';
import '../../utils/firebase_error_messages.dart';
import '../../widgets/admin_shell.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_dropdown_field.dart';
import '../../widgets/app_text_fields.dart';
import '../../widgets/content_cards.dart';

class AdminGuidesScreen extends StatefulWidget {
  const AdminGuidesScreen({super.key});

  static const routeName = '/admin/guides';

  @override
  State<AdminGuidesScreen> createState() => _AdminGuidesScreenState();
}

class _AdminGuidesScreenState extends State<AdminGuidesScreen> {
  final _searchController = TextEditingController();
  Timer? _searchDebounce;
  String _searchQuery = '';
  bool _isAscendingOrder = true;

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

  bool _matchesGuide(GuideStep step) {
    if (_searchQuery.isEmpty) {
      return true;
    }

    final haystacks = <String>[step.title];
    return haystacks.any((item) => item.toLowerCase().contains(_searchQuery));
  }

  @override
  Widget build(BuildContext context) {
    final content = AppContentScope.of(context);
    final steps = content.primaryGuideSteps;
    final filteredSteps = steps.where(_matchesGuide).toList(growable: true)
      ..sort((left, right) {
        final comparison = left.number.compareTo(right.number);
        return _isAscendingOrder ? comparison : -comparison;
      });
    final titleCount = _searchQuery.isEmpty
        ? '${steps.length}'
        : '${filteredSteps.length} dari ${steps.length}';

    return AdminShell(
      title: 'Panduan Penanganan',
      bottomTab: AdminBottomTab.guides,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          _GuidesHeader(onAction: () => _showGuideForm(context)),
          const SizedBox(height: 18),
          AppTextField(
            label: 'Cari panduan',
            hintText: 'Cari judul panduan',
            controller: _searchController,
            prefixIcon: const Icon(Icons.search_rounded),
            textInputAction: TextInputAction.search,
            onChanged: _handleSearchChanged,
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Urutan Langkah ($titleCount)',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 12),
              _SortOrderToggle(
                isAscending: _isAscendingOrder,
                onPressed: () {
                  setState(() {
                    _isAscendingOrder = !_isAscendingOrder;
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (filteredSteps.isEmpty)
            const _SearchResultEmptyState(
              title: 'Panduan tidak ditemukan',
              description: 'Coba judul panduan lain.',
            )
          else
            ...filteredSteps.map(
              (step) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _GuideCard(
                  step: step,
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
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _GuideFormSheet(step: step),
    );
    if (saved == true && context.mounted) {
      AppFeedback.success(
        context,
        step == null
            ? 'Langkah berhasil ditambahkan.'
            : 'Langkah berhasil diperbarui.',
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context, GuideStep step) async {
    final content = AppContentScope.of(context);
    final confirmed = await AppDialogs.confirm(
      context,
      title: 'Hapus langkah',
      message: 'Hapus langkah ${step.number} dari panduan pasien?',
      confirmText: 'Hapus',
      danger: true,
    );

    if (confirmed != true) {
      return;
    }

    await content.deleteGuideStep(step.id);
    if (!context.mounted) {
      return;
    }
    AppFeedback.success(context, 'Langkah berhasil dihapus.');
  }
}

class _SortOrderToggle extends StatelessWidget {
  const _SortOrderToggle({required this.isAscending, required this.onPressed});

  final bool isAscending;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final icon = isAscending
        ? Icons.arrow_upward_rounded
        : Icons.arrow_downward_rounded;

    return Tooltip(
      message: isAscending
          ? 'Urutkan dari nomor kecil ke besar'
          : 'Urutkan dari nomor besar ke kecil',
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.adminPrimary,
          side: BorderSide(color: AppColors.adminAccent.withValues(alpha: 0.5)),
          minimumSize: const Size(44, 42),
          padding: const EdgeInsets.all(10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Icon(icon, size: 18),
      ),
    );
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
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Susun panduan langkah yang tampil untuk penanganan pertama kejang demam.',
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
    required this.onEdit,
    required this.onDelete,
  });

  final GuideStep step;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final accent = switch (step.iconKey) {
      'guide_warning' => AppColors.warning,
      'guide_timer' => AppColors.accent,
      'guide_clothes' => AppColors.success,
      _ => AppColors.adminPrimary,
    };

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(14),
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
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Langkah ${step.number}',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        step.title,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          height: 1.28,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: accent.withValues(alpha: 0.22)),
                  ),
                  child: Icon(step.icon, color: accent, size: 22),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 4,
                height: 72,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Isi panduan',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      step.description,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            height: 1,
            color: AppColors.border,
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
      number: int.parse(_numberController.text.trim()),
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      iconKey: _selectedIconKey,
    );
    try {
      await content.upsertGuideStep(step);
      if (!mounted) {
        return;
      }
      Navigator.pop(context, true);
    } on DuplicateGuideNumberException {
      if (!mounted) {
        return;
      }
      AppFeedback.error(
        context,
        'Nomor urutan itu sudah dipakai langkah lain. Gunakan nomor yang berbeda.',
      );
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
        firebaseActionErrorMessage(error, actionLabel: 'menyimpan langkah'),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      AppFeedback.error(context, 'Langkah belum bisa disimpan. Coba lagi.');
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
                widget.step == null ? 'Tambah Langkah' : 'Ubah Langkah',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 18),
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
                  if (content.isGuideNumberTaken(
                    number,
                    excludingId: widget.step?.id,
                  )) {
                    return 'Nomor urutan sudah dipakai langkah lain.';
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
                validator: (value) => (value == null || value.trim().isEmpty)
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
                validator: (value) => (value == null || value.trim().isEmpty)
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
              const SizedBox(height: 16),
              AppPrimaryButton(
                label: widget.step == null
                    ? 'Simpan Langkah'
                    : 'Perbarui Langkah',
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
