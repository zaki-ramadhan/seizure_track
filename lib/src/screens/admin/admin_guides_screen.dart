import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:video_thumbnail/video_thumbnail.dart';

import '../../config/cloudinary_upload_config.dart';
import '../../data/app_content.dart';
import '../../services/media/cloudinary_upload_service.dart';
import '../../state/app_content_controller.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_dialogs.dart';
import '../../utils/app_feedback.dart';
import '../../utils/firebase_error_messages.dart';
import '../../widgets/admin_media_widgets.dart';
import '../../widgets/admin_shell.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_text_fields.dart';
import '../../widgets/content_cards.dart';
import '../../widgets/guide_media_widgets.dart';

class _GuideMediaProcessingException implements Exception {
  const _GuideMediaProcessingException(this.message);

  final String message;
}

enum _GuideMediaInputSource { local, url }

Color _guideAccentForNumber(int number) {
  // Lerp from adminPrimaryDark (deep green) to adminPrimary (forest green) across 7 steps
  final t = (number - 1).clamp(0, 6) / 6.0;
  return Color.lerp(AppColors.adminPrimaryDark, AppColors.adminPrimary, t) ?? AppColors.adminPrimary;
}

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
      title: 'Panduan Darurat',
      bottomTab: AdminBottomTab.guides,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          _GuidesHeader(onAction: () => _showGuideForm(context)),
          const SizedBox(height: 18),
          AppTextField(
            label: 'Cari panduan',
            hintText: 'Cari judul panduan disini...',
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

    try {
      await content.deleteGuideStep(step.id);
      if (!context.mounted) {
        return;
      }
      AppFeedback.success(context, 'Langkah berhasil dihapus.');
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
        firebaseActionErrorMessage(error, actionLabel: 'menghapus langkah'),
      );
    } catch (_) {
      if (!context.mounted) {
        return;
      }
      AppFeedback.error(context, 'Langkah belum bisa dihapus. Coba lagi.');
    }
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
                      'Susun panduan darurat yang tampil untuk penanganan pertama kejang demam.',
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
    final accent = _guideAccentForNumber(step.number);
    final mediaAssets = step.displayMediaAssets;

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
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: accent,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.2,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        step.title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              height: 1.28,
                            ),
                      ),
                    ],
                  ),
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
          const SizedBox(height: 10),
          if (mediaAssets.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                'Belum ada foto atau video panduan.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                const spacing = 12.0;
                final maxWidth = constraints.maxWidth;
                final columnCount = mediaAssets.length == 1
                    ? 1
                    : maxWidth >= 560
                    ? 2
                    : 1;
                final tileWidth =
                    (maxWidth - ((columnCount - 1) * spacing)) / columnCount;
                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: [
                    for (final asset in mediaAssets)
                      SizedBox(
                        width: tileWidth,
                        child: _GuideMediaPreviewCard(
                          asset: asset,
                          accent: accent,
                          onTap: () =>
                              openAdminMediaPreview(context, asset),
                        ),
                      ),
                  ],
                );
              },
            ),
          const SizedBox(height: 16),
          Container(width: double.infinity, height: 1, color: AppColors.border),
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

class _GuideMediaPreviewCard extends StatelessWidget {
  const _GuideMediaPreviewCard({
    required this.asset,
    required this.accent,
    required this.onTap,
  });

  final GuideMediaAsset asset;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Ink(
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: GuideMediaThumbnail(
                  accent: accent,
                  memoryBytes: asset.previewImageBytes,
                  networkUrl: asset.isImage ? asset.imageSource : null,
                  isVideo: asset.isVideo,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(18),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      asset.isImage ? 'Lihat foto' : 'Putar video',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Icon(
                    asset.isImage
                        ? Icons.zoom_in_rounded
                        : Icons.play_arrow_rounded,
                    size: 18,
                    color: accent,
                  ),
                ],
              ),
            ),
          ],
        ),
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
  static const _maxSourceImageBytes = 6 * 1024 * 1024;
  static const _maxStoredImageBytes = 360 * 1024;
  static const _maxUploadVideoBytes = 250 * 1024 * 1024;
  static const _maxMediaAssetCount = 6;
  static const _maxVideoAssetCount = 2;
  static const _supportedImageExtensions = <String>{
    'jpg',
    'jpeg',
    'png',
    'webp',
  };
  static const _supportedVideoExtensions = <String>{
    'mp4',
    'mov',
    'm4v',
    'webm',
  };
  static const _supportedRemoteImageExtensions = <String>{
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
    '.gif',
  };
  static const _supportedRemoteVideoExtensions = <String>{
    '.mp4',
    '.mov',
    '.m4v',
    '.webm',
    '.m3u8',
  };

  final _formKey = GlobalKey<FormState>();
  final _numberController = TextEditingController();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final List<AdminMediaDraft> _mediaAssets = [];
  final CloudinaryUploadService _uploadService = CloudinaryUploadService();
  bool _didSetInitialValues = false;
  int? _initialSuggestedNumber;
  bool _isSubmitting = false;
  bool _isProcessingMedia = false;
  String? _assetBusyLabel;
  http.Client? _activeUploadClient;
  double _uploadProgress = 0.0;
  String _uploadProgressText = '';
  bool _isCancelled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didSetInitialValues) {
      return;
    }

    final step = widget.step;
    if (step == null) {
      final suggestedNumber = AppContentScope.of(
        context,
      ).nextAvailableGuideNumber();
      _initialSuggestedNumber = suggestedNumber;
      _numberController.text = '$suggestedNumber';
      _didSetInitialValues = true;
      return;
    }

    _initialSuggestedNumber = step.number;
    _numberController.text = '${step.number}';
    _titleController.text = step.title;
    _descriptionController.text = step.description;
    _mediaAssets
      ..clear()
      ..addAll(step.displayMediaAssets.map(AdminMediaDraft.fromAsset));
    _didSetInitialValues = true;
  }

  void _resetNumberToInitialSuggestion() {
    final suggestedNumber = _initialSuggestedNumber;
    if (suggestedNumber == null) {
      return;
    }
    _numberController.text = '$suggestedNumber';
    _formKey.currentState?.validate();
  }

  int get _videoAssetCount => _mediaAssets.where((item) => item.isVideo).length;
  bool get _isAssetBusy => _isProcessingMedia || _isSubmitting;
  String? get _effectiveAssetBusyLabel {
    if (_assetBusyLabel != null && _assetBusyLabel!.trim().isNotEmpty) {
      return _assetBusyLabel;
    }
    if (_isSubmitting) {
      return 'Menyimpan perubahan...';
    }
    return null;
  }

  String get _cloudinarySetupHint {
    if (CloudinaryUploadConfig.current.isReady) {
      return 'Media lokal akan diunggah ke layanan media aplikasi. Jika file terlalu besar, gunakan tautan luar langsung.';
    }
    return 'Unggah file lokal butuh konfigurasi media aplikasi. Jika belum siap, gunakan tautan luar langsung untuk sementara.';
  }

  @override
  void dispose() {
    _numberController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _chooseImageSource({int? replaceIndex}) async {
    if (_isAssetBusy) {
      return;
    }
    if (replaceIndex == null &&
        !_validateCanAddMedia(typeKey: GuideMediaAssetTypeCatalog.image)) {
      return;
    }
    final source = await _showSourcePickerSheet(
      title: replaceIndex == null ? 'Tambah Foto' : 'Ubah Foto',
      localLabel: 'Unggah file lokal',
      urlLabel: 'Gunakan tautan luar',
      helper:
          'Pilih file lokal untuk diunggah ke layanan media aplikasi. Jika ukuran terlalu besar atau sudah dihosting di tempat lain, gunakan tautan luar.',
    );
    if (!mounted || source == null) {
      return;
    }
    if (source == _GuideMediaInputSource.local) {
      await _pickLocalImage(replaceIndex: replaceIndex);
      return;
    }
    await _pickImageUrl(replaceIndex: replaceIndex);
  }

  Future<void> _chooseVideoSource({int? replaceIndex}) async {
    if (_isAssetBusy) {
      return;
    }
    if (replaceIndex == null &&
        !_validateCanAddMedia(typeKey: GuideMediaAssetTypeCatalog.video)) {
      return;
    }
    final source = await _showSourcePickerSheet(
      title: replaceIndex == null ? 'Tambah Video' : 'Ubah Video',
      localLabel: 'Unggah file lokal',
      urlLabel: 'Gunakan tautan luar',
      helper:
          'Video lokal akan diunggah ke layanan media aplikasi. Jika ukuran lebih dari 250 MB, gunakan tautan video langsung dari luar.',
    );
    if (!mounted || source == null) {
      return;
    }
    if (source == _GuideMediaInputSource.local) {
      await _pickLocalVideo(replaceIndex: replaceIndex);
      return;
    }
    await _pickVideoUrl(replaceIndex: replaceIndex);
  }

  Future<_GuideMediaInputSource?> _showSourcePickerSheet({
    required String title,
    required String localLabel,
    required String urlLabel,
    required String helper,
  }) {
    return showModalBottomSheet<_GuideMediaInputSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  helper,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 18),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: Color(0x141F6FA5),
                    child: Icon(
                      Icons.upload_file_rounded,
                      color: AppColors.adminPrimary,
                    ),
                  ),
                  title: Text(localLabel),
                  subtitle: const Text('Upload file langsung dari perangkat'),
                  onTap: () =>
                      Navigator.pop(context, _GuideMediaInputSource.local),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: Color(0x141F6FA5),
                    child: Icon(
                      Icons.link_rounded,
                      color: AppColors.adminPrimary,
                    ),
                  ),
                  title: Text(urlLabel),
                  subtitle: const Text('Gunakan link dari hosting luar'),
                  onTap: () =>
                      Navigator.pop(context, _GuideMediaInputSource.url),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickLocalImage({int? replaceIndex}) async {
    await _runAssetTask(
      replaceIndex == null ? 'Memproses foto...' : 'Mengganti foto...',
      () async {
        if (!_uploadService.isReady) {
          throw CloudinaryUploadException(_uploadService.missingConfigMessage);
        }
        final result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: _supportedImageExtensions.toList()..sort(),
          allowMultiple: false,
          withData: true,
        );
        if (result == null || result.files.isEmpty) {
          return;
        }

        final file = result.files.single;
        final extension = file.extension?.toLowerCase() ?? '';
        if (!_supportedImageExtensions.contains(extension)) {
          throw const _GuideMediaProcessingException(
            'Format foto belum didukung. Gunakan JPG, JPEG, PNG, atau WEBP.',
          );
        }
        if (file.size <= 0) {
          throw const _GuideMediaProcessingException(
            'Foto belum bisa dibaca. Pilih file lain.',
          );
        }
        if (file.size > _maxSourceImageBytes) {
          throw const _GuideMediaProcessingException(
            'Ukuran foto lokal maksimal 6 MB. Jika butuh file lebih besar, gunakan tautan foto dari luar.',
          );
        }

        final sourceBytes = file.bytes;
        if (sourceBytes == null || sourceBytes.isEmpty) {
          throw const _GuideMediaProcessingException(
            'Foto belum bisa dibaca. Pilih file lain.',
          );
        }

        final compressed = _buildCompressedImageBytes(sourceBytes);
        _applyDraft(
          replaceIndex: replaceIndex,
          draft: AdminMediaDraft(
            id: replaceIndex == null
                ? 'guide-media-${DateTime.now().microsecondsSinceEpoch}'
                : _mediaAssets[replaceIndex].id,
            typeKey: GuideMediaAssetTypeCatalog.image,
            previewImageData: _buildDataUri(compressed, 'image/jpeg'),
            pendingImageBytes: compressed,
            pendingContentType: 'image/jpeg',
            pendingByteSize: compressed.length,
          ),
        );
      },
    );
  }

  Future<void> _pickImageUrl({int? replaceIndex}) async {
    final previousAsset = replaceIndex == null
        ? null
        : _mediaAssets[replaceIndex];
    final result = await _showImageUrlDialog(
      initialUrl: previousAsset?.imageUrl ?? '',
    );
    if (!mounted || result == null) {
      return;
    }
    _applyDraft(
      replaceIndex: replaceIndex,
      draft: AdminMediaDraft(
        id: replaceIndex == null
            ? 'guide-media-${DateTime.now().microsecondsSinceEpoch}'
            : previousAsset!.id,
        typeKey: GuideMediaAssetTypeCatalog.image,
        imageUrl: result,
      ),
    );
  }

  Future<void> _pickLocalVideo({int? replaceIndex}) async {
    await _runAssetTask(
      replaceIndex == null ? 'Menyiapkan video...' : 'Mengganti video...',
      () async {
        if (!_uploadService.isReady) {
          throw CloudinaryUploadException(_uploadService.missingConfigMessage);
        }
        final result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: _supportedVideoExtensions.toList()..sort(),
          allowMultiple: false,
          withData: false,
        );
        if (result == null || result.files.isEmpty) {
          return;
        }

        final file = result.files.single;
        final extension = file.extension?.toLowerCase() ?? '';
        if (!_supportedVideoExtensions.contains(extension)) {
          throw const _GuideMediaProcessingException(
            'Format video belum didukung. Gunakan MP4, MOV, M4V, atau WEBM.',
          );
        }
        if (file.size <= 0) {
          throw const _GuideMediaProcessingException(
            'Video belum bisa dibaca. Pilih file lain.',
          );
        }
        if (file.size > _maxUploadVideoBytes) {
          throw const _GuideMediaProcessingException(
            'Ukuran video lokal maksimal 250 MB. Gunakan tautan luar untuk video yang lebih besar.',
          );
        }

        final path = file.path?.trim() ?? '';
        if (path.isEmpty) {
          throw const _GuideMediaProcessingException(
            'Video lokal belum bisa dibaca dari perangkat ini. Gunakan tautan luar.',
          );
        }

        final previewImageData = await _buildVideoPreviewData(videoPath: path);
        final previousAsset = replaceIndex == null
            ? null
            : _mediaAssets[replaceIndex];
        final fallbackLabel = _fileNameWithoutExtension(file.name);
        _applyDraft(
          replaceIndex: replaceIndex,
          draft: AdminMediaDraft(
            id: replaceIndex == null
                ? 'guide-media-${DateTime.now().microsecondsSinceEpoch}'
                : previousAsset!.id,
            typeKey: GuideMediaAssetTypeCatalog.video,
            videoLabel: previousAsset?.videoLabel.trim().isNotEmpty == true
                ? previousAsset!.videoLabel.trim()
                : fallbackLabel,
            previewImageData: previewImageData,
            pendingFilePath: path,
            pendingFileName: file.name,
            pendingContentType: _contentTypeForVideoExtension(extension),
            pendingByteSize: file.size,
          ),
        );
      },
    );
  }

  Future<void> _pickVideoUrl({int? replaceIndex}) async {
    final previousAsset = replaceIndex == null
        ? null
        : _mediaAssets[replaceIndex];
    final result = await _showVideoUrlDialog(
      initialUrl: previousAsset?.videoUrl ?? '',
      initialLabel: previousAsset?.videoLabel ?? '',
    );
    if (!mounted || result == null) {
      return;
    }

    await _runAssetTask('Menyiapkan preview video...', () async {
      final previewImageData = await _buildVideoPreviewData(
        videoUrl: result.url,
      );
      _applyDraft(
        replaceIndex: replaceIndex,
        draft: AdminMediaDraft(
          id: replaceIndex == null
              ? 'guide-media-${DateTime.now().microsecondsSinceEpoch}'
              : previousAsset!.id,
          typeKey: GuideMediaAssetTypeCatalog.video,
          videoUrl: result.url,
          videoLabel: result.label,
          previewImageData: previewImageData,
        ),
      );
    });
  }

  Future<String?> _showImageUrlDialog({required String initialUrl}) async {
    final urlController = TextEditingController(text: initialUrl);
    String? validationMessage;

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Tautan Foto'),
              content: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppTextField(
                      label: 'URL foto',
                      hintText: 'https://...jpg atau tautan gambar lain',
                      controller: urlController,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Gunakan tautan foto langsung dari hosting luar. Tautan seperti halaman Google Drive atau media sosial tidak didukung.',
                      style: Theme.of(dialogContext).textTheme.bodySmall
                          ?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.45,
                          ),
                    ),
                    if (validationMessage != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        validationMessage!,
                        style: Theme.of(dialogContext).textTheme.bodySmall
                            ?.copyWith(
                              color: AppColors.danger,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: () {
                    final normalizedUrl = _normalizeRemoteImageUrl(
                      urlController.text,
                    );
                    if (normalizedUrl == null) {
                      setDialogState(() {
                        validationMessage =
                            'Gunakan tautan foto langsung yang valid, misalnya URL JPG, JPEG, PNG, WEBP, atau GIF.';
                      });
                      return;
                    }
                    Navigator.pop(dialogContext, normalizedUrl);
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    urlController.dispose();
    return result;
  }

  Future<({String url, String label})?> _showVideoUrlDialog({
    required String initialUrl,
    required String initialLabel,
  }) async {
    final urlController = TextEditingController(text: initialUrl);
    final labelController = TextEditingController(text: initialLabel);
    String? validationMessage;

    final result = await showDialog<({String url, String label})>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Tautan Video'),
              content: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppTextField(
                      label: 'URL video',
                      hintText: 'https://...mp4 atau tautan video langsung',
                      controller: urlController,
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      label: 'Label video',
                      hintText: 'Opsional, misalnya Video posisi aman',
                      controller: labelController,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Gunakan tautan video langsung yang bisa diputar di aplikasi. Tautan seperti YouTube, Google Drive, atau TikTok tidak didukung di player ini.',
                      style: Theme.of(dialogContext).textTheme.bodySmall
                          ?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.45,
                          ),
                    ),
                    if (validationMessage != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        validationMessage!,
                        style: Theme.of(dialogContext).textTheme.bodySmall
                            ?.copyWith(
                              color: AppColors.danger,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: () {
                    final normalizedUrl = _normalizeRemoteVideoUrl(
                      urlController.text,
                    );
                    if (normalizedUrl == null) {
                      setDialogState(() {
                        validationMessage =
                            'Gunakan tautan video langsung yang valid, misalnya URL MP4, MOV, M4V, WEBM, atau M3U8.';
                      });
                      return;
                    }
                    Navigator.pop(dialogContext, (
                      url: normalizedUrl,
                      label: labelController.text.trim(),
                    ));
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    urlController.dispose();
    labelController.dispose();
    return result;
  }

  String? _normalizeRemoteUrl(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) {
      return null;
    }
    return trimmed;
  }

  String? _normalizeRemoteImageUrl(String value) {
    final normalized = _normalizeRemoteUrl(value);
    if (normalized == null) {
      return null;
    }
    final path = Uri.parse(normalized).path.toLowerCase();
    final isSupported = _supportedRemoteImageExtensions.any(
      (item) => path.endsWith(item),
    );
    return isSupported ? normalized : null;
  }

  String? _normalizeRemoteVideoUrl(String value) {
    final normalized = _normalizeRemoteUrl(value);
    if (normalized == null) {
      return null;
    }
    final path = Uri.parse(normalized).path.toLowerCase();
    final isSupported = _supportedRemoteVideoExtensions.any(
      (item) => path.endsWith(item),
    );
    return isSupported ? normalized : null;
  }

  bool _validateCanAddMedia({required String typeKey}) {
    if (_mediaAssets.length >= _maxMediaAssetCount) {
      AppFeedback.warning(
        context,
        'Maksimal $_maxMediaAssetCount aset untuk satu panduan darurat.',
      );
      return false;
    }
    if (typeKey == GuideMediaAssetTypeCatalog.video &&
        _videoAssetCount >= _maxVideoAssetCount) {
      AppFeedback.warning(
        context,
        'Maksimal $_maxVideoAssetCount video untuk satu panduan darurat.',
      );
      return false;
    }
    return true;
  }

  void _applyDraft({
    required int? replaceIndex,
    required AdminMediaDraft draft,
  }) {
    if (!mounted) {
      return;
    }
    setState(() {
      if (replaceIndex == null) {
        _mediaAssets.add(draft);
      } else {
        _mediaAssets[replaceIndex] = draft;
      }
    });
  }

  Future<void> _editAssetAt(int index) async {
    if (index < 0 || index >= _mediaAssets.length) {
      return;
    }
    final asset = _mediaAssets[index];
    if (asset.isImage) {
      await _chooseImageSource(replaceIndex: index);
      return;
    }
    await _chooseVideoSource(replaceIndex: index);
  }

  void _removeAsset(int index) {
    setState(() {
      _mediaAssets.removeAt(index);
    });
  }

  Uint8List _buildCompressedImageBytes(Uint8List sourceBytes) {
    final decoded = img.decodeImage(sourceBytes);
    if (decoded == null) {
      throw const _GuideMediaProcessingException(
        'Foto belum bisa diproses. Gunakan gambar lain.',
      );
    }

    const widths = <int>[1280, 1080, 900, 720];
    const qualities = <int>[82, 74, 66, 58];

    for (final width in widths) {
      final resized = decoded.width > width
          ? img.copyResize(decoded, width: width)
          : decoded;
      for (final quality in qualities) {
        final encoded = Uint8List.fromList(
          img.encodeJpg(resized, quality: quality),
        );
        if (encoded.length <= _maxStoredImageBytes) {
          return encoded;
        }
      }
    }

    throw const _GuideMediaProcessingException(
      'Ukuran foto terlalu besar. Pilih foto lain yang lebih ringan.',
    );
  }

  Future<String> _buildVideoPreviewData({
    String? videoPath,
    String? videoUrl,
  }) async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
      return '';
    }
    try {
      final bytes = await VideoThumbnail.thumbnailData(
        video: videoPath ?? Uri.encodeFull(videoUrl!),
        imageFormat: ImageFormat.JPEG,
        maxWidth: 640,
        quality: 62,
      );
      if (bytes == null || bytes.isEmpty) {
        return '';
      }
      return _buildDataUri(bytes, 'image/jpeg');
    } catch (_) {
      return '';
    }
  }

  String _buildDataUri(Uint8List bytes, String mimeType) {
    return 'data:$mimeType;base64,${base64Encode(bytes)}';
  }

  String _fileNameWithoutExtension(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return 'Video panduan';
    }
    final dotIndex = trimmed.lastIndexOf('.');
    if (dotIndex <= 0) {
      return trimmed;
    }
    return trimmed.substring(0, dotIndex);
  }

  String _contentTypeForVideoExtension(String extension) {
    return switch (extension) {
      'mov' => 'video/quicktime',
      'm4v' => 'video/x-m4v',
      'webm' => 'video/webm',
      _ => 'video/mp4',
    };
  }

  Future<void> _runAssetTask(
    String busyLabel,
    Future<void> Function() action,
  ) async {
    setState(() {
      _isProcessingMedia = true;
      _assetBusyLabel = busyLabel;
    });
    try {
      await action();
    } on _GuideMediaProcessingException catch (error) {
      if (!mounted) {
        return;
      }
      AppFeedback.error(context, error.message);
    } on CloudinaryUploadException catch (error) {
      if (!mounted) {
        return;
      }
      AppFeedback.error(context, error.message);
    } catch (_) {
      if (!mounted) {
        return;
      }
      AppFeedback.error(context, 'Aset belum bisa diproses. Coba lagi.');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessingMedia = false;
          _assetBusyLabel = null;
        });
      }
    }
  }

  Future<List<GuideMediaAsset>> _persistDraftAssets(String stepId) async {
    final persisted = <GuideMediaAsset>[];
    final uploads = _mediaAssets.where((d) => (d.isImage && d.pendingImageBytes != null) || (d.isVideo && d.pendingFilePath.trim().isNotEmpty)).toList();
    int currentUpload = 0;

    for (final draft in _mediaAssets) {
      final needsUpload = (draft.isImage && draft.pendingImageBytes != null) || (draft.isVideo && draft.pendingFilePath.trim().isNotEmpty);
      if (needsUpload) {
        currentUpload++;
        final typeLabel = draft.isImage ? 'foto' : 'video';
        setState(() {
          _assetBusyLabel = 'Mengunggah $typeLabel ($currentUpload/${uploads.length})...';
          _uploadProgress = 0.0;
          _uploadProgressText = '';
        });
      }
      final asset = await _persistSingleDraft(
        draft: draft,
        stepId: stepId,
        onProgressUpdate: (sent, total) {
          if (mounted) {
            setState(() {
              _uploadProgress = sent / total;
              _uploadProgressText = '${(sent / 1024 / 1024).toStringAsFixed(1)} MB / ${(total / 1024 / 1024).toStringAsFixed(1)} MB';
              if (sent == total) {
                _assetBusyLabel = 'Memproses di server...';
              }
            });
          }
        },
      );
      persisted.add(asset);
    }

    setState(() {
      _assetBusyLabel = 'Menyimpan data...';
    });
    return persisted;
  }

  Future<GuideMediaAsset> _persistSingleDraft({
    required AdminMediaDraft draft,
    required String stepId,
    required void Function(int sent, int total) onProgressUpdate,
  }) async {
    if (draft.isImage && draft.pendingImageBytes != null) {
      final publicId =
          '${_sanitizeRemoteId(stepId)}/${_sanitizeRemoteId(draft.id)}-${DateTime.now().millisecondsSinceEpoch}';
      final result = await _uploadService.uploadBytes(
        bytes: draft.pendingImageBytes!,
        fileName: '${draft.id}.jpg',
        type: CloudinaryUploadType.image,
        publicId: publicId,
        client: _activeUploadClient,
        onProgress: onProgressUpdate,
      );
      return GuideMediaAsset(
        id: draft.id,
        typeKey: draft.typeKey,
        imageUrl: result.secureUrl,
        imageStoragePath: result.publicId,
      );
    }

    if (draft.isVideo && draft.pendingFilePath.trim().isNotEmpty) {
      final extension = draft.pendingFileName.contains('.')
          ? draft.pendingFileName.split('.').last.toLowerCase()
          : 'mp4';
      final publicId =
          '${_sanitizeRemoteId(stepId)}/${_sanitizeRemoteId(draft.id)}-${DateTime.now().millisecondsSinceEpoch}';
      final result = await _uploadService.uploadFile(
        filePath: draft.pendingFilePath,
        fileName: '${draft.id}.$extension',
        type: CloudinaryUploadType.video,
        publicId: publicId,
        client: _activeUploadClient,
        onProgress: onProgressUpdate,
      );
      return GuideMediaAsset(
        id: draft.id,
        typeKey: draft.typeKey,
        videoUrl: result.secureUrl,
        videoStoragePath: result.publicId,
        videoLabel: draft.videoLabel,
        previewImageData: draft.previewImageData,
      );
    }

    return draft.toAsset();
  }

  String _sanitizeRemoteId(String value) {
    final normalized = value.trim().toLowerCase();
    if (normalized.isEmpty) {
      return 'media';
    }
    final sanitized = normalized.replaceAll(RegExp(r'[^a-z0-9_-]+'), '-');
    return sanitized.replaceAll(RegExp(r'-+'), '-');
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    _isCancelled = false;
    _activeUploadClient = http.Client();
    _uploadProgress = 0.0;
    _uploadProgressText = '';

    setState(() {
      _isSubmitting = true;
      _assetBusyLabel = 'Menyimpan perubahan...';
    });

    final content = AppContentScope.of(context);
    final stepId =
        widget.step?.id ?? 'guide-${DateTime.now().microsecondsSinceEpoch}';
    try {
      final persistedAssets = await _persistDraftAssets(stepId);
      final step = GuideStep(
        id: stepId,
        number: int.parse(_numberController.text.trim()),
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        mediaAssets: persistedAssets,
      );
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
    } on CloudinaryUploadException catch (error) {
      if (!mounted) {
        return;
      }
      if (_isCancelled) {
        AppFeedback.info(context, 'Penyimpanan langkah dibatalkan.');
      } else {
        AppFeedback.error(context, error.message);
      }
    } on FirebaseException catch (error) {
      if (!mounted) {
        return;
      }
      AppFeedback.error(
        context,
        firebaseActionErrorMessage(error, actionLabel: 'menyimpan langkah'),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }
      if (_isCancelled) {
        AppFeedback.info(context, 'Penyimpanan langkah dibatalkan.');
      } else {
        AppFeedback.error(context, 'Langkah belum bisa disimpan. Coba lagi.');
      }
    } finally {
      _activeUploadClient?.close();
      _activeUploadClient = null;
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _assetBusyLabel = null;
          _uploadProgress = 0.0;
          _uploadProgressText = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final content = AppContentScope.of(context);
    return Stack(
      children: [
        Container(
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
                  RichText(
                    text: TextSpan(
                      text: 'Nomor urutan',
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
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _numberController,
                          keyboardType: TextInputType.number,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                          decoration: InputDecoration(
                            hintText: '${_initialSuggestedNumber ?? 1}',
                          ),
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
                      ),
                      if (widget.step == null) ...[
                        const SizedBox(width: 8),
                        Tooltip(
                          message: 'Kembalikan ke nomor default',
                          child: SizedBox(
                            width: 56,
                            height: 56,
                            child: IconButton(
                              onPressed: _resetNumberToInitialSuggestion,
                              icon: const Icon(Icons.refresh_rounded),
                              color: AppColors.textSecondary,
                              padding: EdgeInsets.zero,
                              style: IconButton.styleFrom(
                                backgroundColor: AppColors.surfaceMuted,
                                foregroundColor: AppColors.textSecondary,
                                minimumSize: const Size(56, 56),
                                side: const BorderSide(color: AppColors.border),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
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
                  const SizedBox(height: 8),
                  AdminAssetManagerCard(
                    assets: _mediaAssets,
                    isBusy: _isAssetBusy,
                    busyLabel: _effectiveAssetBusyLabel,
                    accentColor: _guideAccentForNumber(
                      int.tryParse(_numberController.text.trim()) ?? 1,
                    ),
                    helperText:
                        'Foto lokal: JPG/JPEG/PNG/WEBP, maks 6 MB, akan dikompres sebelum diunggah. Video lokal: MP4/MOV/M4V/WEBM, maks 250 MB. $_cloudinarySetupHint',
                    onAddImage: () {
                      unawaited(_chooseImageSource());
                    },
                    onAddVideo: () {
                      unawaited(_chooseVideoSource());
                    },
                    onEditAsset: (index) {
                      unawaited(_editAssetAt(index));
                    },
                    onRemoveAsset: _removeAsset,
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
        ),
        if (_isAssetBusy)
          Positioned.fill(
            child: Container(
              color: Colors.black.withValues(alpha: 0.5),
              alignment: Alignment.center,
              child: Card(
                elevation: 4,
                margin: const EdgeInsets.symmetric(horizontal: 32),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_isSubmitting && _uploadProgress > 0.0) ...[
                        SizedBox(
                          width: 260,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: _uploadProgress,
                                  minHeight: 10,
                                  backgroundColor: AppColors.border,
                                  valueColor: const AlwaysStoppedAnimation<Color>(
                                    AppColors.adminPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${(_uploadProgress * 100).toInt()}%',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    _uploadProgressText,
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        const CircularProgressIndicator(
                          color: AppColors.adminPrimary,
                        ),
                      ],
                      const SizedBox(height: 18),
                      Text(
                        _effectiveAssetBusyLabel ?? 'Memproses aset...',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      if (_isSubmitting) ...[
                        const SizedBox(height: 20),
                        SizedBox(
                          width: 260,
                          child: AppSecondaryButton(
                            label: 'Batal Unggah',
                            icon: Icons.close,
                            foregroundColor: AppColors.danger,
                            borderColor: AppColors.danger.withValues(alpha: 0.3),
                            verticalPadding: 14,
                            onPressed: () {
                              _isCancelled = true;
                              _activeUploadClient?.close();
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
