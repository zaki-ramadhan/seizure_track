import 'dart:async';
import 'dart:convert';
import 'dart:io';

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

    final haystacks = <String>[topic.title, topic.tabLabel];
    return haystacks.any((item) => item.toLowerCase().contains(_searchQuery));
  }

  @override
  Widget build(BuildContext context) {
    final content = AppContentScope.of(context);
    final topics = content.primaryEducationTopics.where((t) => t.id != 'global-video').toList();
    final filteredTopics = topics.where(_matchesTopic).toList();

    final globalVideoTopic = content.primaryEducationTopics.firstWhere(
      (t) => t.id == 'global-video',
      orElse: () => const EducationTopic(
        id: 'global-video',
        tabLabel: '',
        title: '',
        description: '',
        highlightTitle: '',
        bullets: [],
      ),
    );

    return AdminShell(
      title: 'Materi Edukasi',
      bottomTab: AdminBottomTab.topics,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          _TopicsHeader(onAction: () => _showTopicForm(context)),
          const SizedBox(height: 18),
          _GlobalVideoSection(
            globalVideoTopic: globalVideoTopic,
            onEdit: () => _showTopicForm(context, topic: globalVideoTopic),
            onDelete: () => _deleteGlobalVideo(context, globalVideoTopic),
          ),
          const SizedBox(height: 18),
          AppTextField(
            label: 'Cari materi',
            hintText: 'Cari judul atau kategori disini...',
            controller: _searchController,
            prefixIcon: const Icon(Icons.search_rounded),
            textInputAction: TextInputAction.search,
            onChanged: _handleSearchChanged,
          ),
          const SizedBox(height: 18),
          Text(
            'Semua Materi (${filteredTopics.length})',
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

  Future<void> _showTopicForm(BuildContext context, {EducationTopic? topic}) async {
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

  Future<void> _confirmDelete(BuildContext context, EducationTopic topic) async {
    final content = AppContentScope.of(context);
    final confirmed = await AppDialogs.confirm(
      context,
      title: 'Hapus materi',
      message: 'Hapus materi "${topic.tabLabel}" dari edukasi pasien?',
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

  Future<void> _deleteGlobalVideo(BuildContext context, EducationTopic globalVideoTopic) async {
    final content = AppContentScope.of(context);
    final confirmed = await AppDialogs.confirm(
      context,
      title: 'Hapus Video Utama',
      message: 'Hapus video utama edukasi? Konten akan kembali menggunakan gambar default.',
      confirmText: 'Hapus',
      danger: true,
    );

    if (confirmed != true) {
      return;
    }

    try {
      final topic = globalVideoTopic.copyWith(mediaAssets: const []);
      await content.upsertEducationTopic(topic);
      if (!context.mounted) {
        return;
      }
      AppFeedback.success(context, 'Video utama berhasil dihapus.');
    } catch (_) {
      if (!context.mounted) {
        return;
      }
      AppFeedback.error(context, 'Video utama belum bisa dihapus. Coba lagi.');
    }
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
                      'Kelola materi edukasi',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Materi yang Anda tambahkan disini akan langsung tampil di menu edukasi aplikasi pasien.',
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
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.adminPrimary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  topic.tabLabel,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.adminPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Spacer(),
              _StatusBadge(isPublic: true),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            topic.title,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'Berisi: ${topic.imageAssets.length} poster',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          if (topic.displayMediaAssets.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                'Belum ada foto atau video materi.',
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
                final columnCount = topic.displayMediaAssets.length == 1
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
                    for (final asset in topic.displayMediaAssets)
                      SizedBox(
                        width: tileWidth,
                        child: _TopicMediaPreviewCard(
                          asset: asset,
                          onTap: () => openAdminMediaPreview(context, asset),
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

class _TopicMediaPreviewCard extends StatelessWidget {
  const _TopicMediaPreviewCard({
    required this.asset,
    required this.onTap,
  });

  final GuideMediaAsset asset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const accent = AppColors.adminPrimary;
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

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.isPublic});

  final bool isPublic;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.public_rounded, size: 14, color: AppColors.success),
          const SizedBox(width: 6),
          Text(
            'Publik',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.success,
              fontWeight: FontWeight.w800,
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
  static const _maxSourceImageBytes = 6 * 1024 * 1024;
  static const _maxStoredImageBytes = 360 * 1024;
  static const _maxUploadVideoBytes = 25 * 1024 * 1024;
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
  final _tabLabelController = TextEditingController();
  final _titleController = TextEditingController();
  final List<AdminMediaDraft> _mediaAssets = [];
  final CloudinaryUploadService _uploadService = CloudinaryUploadService();
  bool _isSubmitting = false;
  bool _isProcessingMedia = false;
  String? _assetBusyLabel;

  @override
  void initState() {
    super.initState();
    final topic = widget.topic;
    if (topic == null) {
      _tabLabelController.text = 'Pengertian';
      return;
    }
    _tabLabelController.text = topic.tabLabel;
    _titleController.text = topic.title;
    _mediaAssets
      ..clear()
      ..addAll(topic.displayMediaAssets
          .where((asset) => asset.isImage)
          .map(AdminMediaDraft.fromAsset));
  }

  @override
  void dispose() {
    _tabLabelController.dispose();
    _titleController.dispose();
    super.dispose();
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
          'Pilih file lokal untuk diunggah ke layanan media materi. Jika ukuran terlalu besar atau sudah dihosting di tempat lain, gunakan tautan luar.',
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
          'Video lokal akan diunggah ke layanan media materi. Jika ukuran lebih dari 25 MB, gunakan tautan video langsung dari luar.',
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
          throw const _EducationMediaProcessingException(
            'Format foto belum didukung. Gunakan JPG, JPEG, PNG, atau WEBP.',
          );
        }
        if (file.size <= 0) {
          throw const _EducationMediaProcessingException(
            'Foto belum bisa dibaca. Pilih file lain.',
          );
        }
        if (file.size > _maxSourceImageBytes) {
          throw const _EducationMediaProcessingException(
            'Ukuran foto lokal maksimal 6 MB. Jika butuh file lebih besar, gunakan tautan foto dari luar.',
          );
        }

        final sourceBytes = file.bytes;
        if (sourceBytes == null || sourceBytes.isEmpty) {
          throw const _EducationMediaProcessingException(
            'Foto belum bisa dibaca. Pilih file lain.',
          );
        }

        final compressed = _buildCompressedImageBytes(sourceBytes);
        _applyDraft(
          replaceIndex: replaceIndex,
          draft: AdminMediaDraft(
            id: replaceIndex == null
                ? 'edu-media-${DateTime.now().microsecondsSinceEpoch}'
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
            ? 'edu-media-${DateTime.now().microsecondsSinceEpoch}'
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
          throw const _EducationMediaProcessingException(
            'Format video belum didukung. Gunakan MP4, MOV, M4V, atau WEBM.',
          );
        }
        if (file.size <= 0) {
          throw const _EducationMediaProcessingException(
            'Video belum bisa dibaca. Pilih file lain.',
          );
        }
        if (file.size > _maxUploadVideoBytes) {
          throw const _EducationMediaProcessingException(
            'Ukuran video lokal maksimal 25 MB. Gunakan tautan luar untuk video yang lebih besar.',
          );
        }

        final path = file.path?.trim() ?? '';
        if (path.isEmpty) {
          throw const _EducationMediaProcessingException(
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
                ? 'edu-media-${DateTime.now().microsecondsSinceEpoch}'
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
              ? 'edu-media-${DateTime.now().microsecondsSinceEpoch}'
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
                      hintText: 'Opsional, misalnya Video tutorial materi',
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
        'Maksimal $_maxMediaAssetCount aset untuk satu materi.',
      );
      return false;
    }
    if (typeKey == GuideMediaAssetTypeCatalog.video &&
        _videoAssetCount >= _maxVideoAssetCount) {
      AppFeedback.warning(
        context,
        'Maksimal $_maxVideoAssetCount video untuk satu materi.',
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
      throw const _EducationMediaProcessingException(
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

    throw const _EducationMediaProcessingException(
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
      return 'Video materi';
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
    } on _EducationMediaProcessingException catch (error) {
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

  Future<void> _submit() async {
    final isGlobalVideo = widget.topic?.id == 'global-video';
    if (!isGlobalVideo && !_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
      _assetBusyLabel = 'Menyimpan perubahan...';
    });

    try {
      final content = AppContentScope.of(context);
      final topicId = widget.topic?.id ?? 'topic-${DateTime.now().millisecondsSinceEpoch}';
      final persistedAssets = await _persistDraftAssets(topicId);

      final topic = EducationTopic(
        id: topicId,
        tabLabel: isGlobalVideo ? 'Video Utama' : _tabLabelController.text.trim(),
        title: isGlobalVideo ? 'Video Utama Edukasi' : _titleController.text.trim(),
        description: '',
        highlightTitle: '',
        bullets: const [],
        mediaAssets: persistedAssets,
      );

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
          _assetBusyLabel = null;
        });
      }
    }
  }

  Future<List<GuideMediaAsset>> _persistDraftAssets(String topicId) async {
    final persisted = <GuideMediaAsset>[];
    for (final draft in _mediaAssets) {
      final asset = await _persistSingleDraft(draft: draft, topicId: topicId);
      persisted.add(asset);
    }
    return persisted;
  }

  Future<GuideMediaAsset> _persistSingleDraft({
    required AdminMediaDraft draft,
    required String topicId,
  }) async {
    if (draft.isImage && draft.pendingImageBytes != null) {
      final publicId =
          '${_sanitizeRemoteId(topicId)}/${_sanitizeRemoteId(draft.id)}-${DateTime.now().millisecondsSinceEpoch}';
      final result = await _uploadService.uploadBytes(
        bytes: draft.pendingImageBytes!,
        fileName: '${draft.id}.jpg',
        type: CloudinaryUploadType.image,
        publicId: publicId,
        folder: CloudinaryUploadConfig.current.educationImageFolder,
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
          '${_sanitizeRemoteId(topicId)}/${_sanitizeRemoteId(draft.id)}-${DateTime.now().millisecondsSinceEpoch}';
      final result = await _uploadService.uploadFile(
        filePath: draft.pendingFilePath,
        fileName: '${draft.id}.$extension',
        type: CloudinaryUploadType.video,
        publicId: publicId,
        folder: CloudinaryUploadConfig.current.educationVideoFolder,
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

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isGlobalVideo = widget.topic?.id == 'global-video';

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
                    isGlobalVideo
                        ? 'Kelola Video Utama'
                        : (widget.topic == null ? 'Tambah Materi' : 'Ubah Materi'),
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 18),
                  if (!isGlobalVideo) ...[
                    AppTextField(
                      label: 'Kategori materi',
                      hintText: 'Misal: Pengertian',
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
                  ],
                  AdminAssetManagerCard(
                    assets: _mediaAssets,
                    isBusy: _isAssetBusy,
                    busyLabel: _effectiveAssetBusyLabel,
                    emptyLabel: isGlobalVideo ? 'Belum ada video utama.' : 'Belum ada poster materi.',
                    helperText: isGlobalVideo
                        ? 'Video: MP4/MOV/M4V/WEBM (maks 25 MB).'
                        : 'Foto: JPG/PNG/WEBP (maks 6 MB).',
                    onAddImage: isGlobalVideo ? null : () => unawaited(_chooseImageSource()),
                    onAddVideo: isGlobalVideo ? () => unawaited(_chooseVideoSource()) : null,
                    onEditAsset: (index) => unawaited(_editAssetAt(index)),
                    onRemoveAsset: _removeAsset,
                  ),
                  const SizedBox(height: 16),
                  AppPrimaryButton(
                    label: isGlobalVideo
                        ? 'Simpan Video'
                        : (widget.topic == null ? 'Simpan Materi' : 'Perbarui Materi'),
                    loadingLabel: 'Menyimpan...',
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
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 20,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(
                        color: AppColors.adminPrimary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _effectiveAssetBusyLabel ?? 'Memproses aset...',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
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

class _EducationMediaProcessingException implements Exception {
  const _EducationMediaProcessingException(this.message);

  final String message;
}

enum _GuideMediaInputSource { local, url }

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

class _GlobalVideoSection extends StatelessWidget {
  const _GlobalVideoSection({
    required this.globalVideoTopic,
    required this.onEdit,
    required this.onDelete,
  });

  final EducationTopic globalVideoTopic;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final hasVideo = globalVideoTopic.videoAssets.isNotEmpty;
    const accent = AppColors.adminPrimary;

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
                      'Video Utama Edukasi',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Video global yang akan tampil di atas semua tab materi edukasi klien.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                Icons.video_library_rounded,
                color: accent.withValues(alpha: 0.8),
                size: 28,
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!hasVideo)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.video_collection_outlined,
                    size: 40,
                    color: AppColors.textSecondary.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Belum ada video utama.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                ],
              ),
            )
          else
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: InkWell(
                  onTap: () => openAdminMediaPreview(
                    context,
                    globalVideoTopic.videoAssets.first,
                    accent: accent,
                  ),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: GuideMediaThumbnail(
                          accent: accent,
                          memoryBytes: globalVideoTopic.videoAssets.first.previewImageBytes,
                          networkUrl: globalVideoTopic.videoAssets.first.videoUrl.isNotEmpty
                              ? globalVideoTopic.videoAssets.first.imageUrl
                              : null,
                          isVideo: true,
                        ),
                      ),
                      Positioned(
                        left: 12,
                        bottom: 12,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            globalVideoTopic.videoAssets.first.videoLabel.isNotEmpty
                                ? globalVideoTopic.videoAssets.first.videoLabel
                                : 'Video Utama',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: AppSecondaryButton(
                  label: hasVideo ? 'Ubah Video' : 'Unggah Video',
                  icon: hasVideo ? Icons.edit_outlined : Icons.upload_rounded,
                  foregroundColor: accent,
                  borderColor: AppColors.adminAccent.withValues(alpha: 0.55),
                  verticalPadding: 12,
                  onPressed: onEdit,
                ),
              ),
              if (hasVideo) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: AppSecondaryButton(
                    label: 'Hapus',
                    icon: Icons.delete_outline_rounded,
                    foregroundColor: AppColors.danger,
                    borderColor: AppColors.danger.withValues(alpha: 0.25),
                    verticalPadding: 12,
                    onPressed: onDelete,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
