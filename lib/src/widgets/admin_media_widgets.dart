import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:photo_view/photo_view.dart';
import '../data/app_content.dart';
import '../theme/app_colors.dart';
import 'app_buttons.dart';
import 'guide_media_widgets.dart';
import 'guide_video_player_sheet.dart';

class AdminMediaDraft {
  const AdminMediaDraft({
    required this.id,
    required this.typeKey,
    this.imageData = '',
    this.imageUrl = '',
    this.imageStoragePath = '',
    this.videoUrl = '',
    this.videoStoragePath = '',
    this.videoLabel = '',
    this.previewImageData = '',
    this.pendingImageBytes,
    this.pendingFilePath = '',
    this.pendingFileName = '',
    this.pendingContentType = '',
    this.pendingByteSize = 0,
  });

  final String id;
  final String typeKey;
  final String imageData;
  final String imageUrl;
  final String imageStoragePath;
  final String videoUrl;
  final String videoStoragePath;
  final String videoLabel;
  final String previewImageData;
  final Uint8List? pendingImageBytes;
  final String pendingFilePath;
  final String pendingFileName;
  final String pendingContentType;
  final int pendingByteSize;

  bool get isImage => typeKey == GuideMediaAssetTypeCatalog.image;
  bool get isVideo => typeKey == GuideMediaAssetTypeCatalog.video;
  bool get hasPendingUpload =>
      pendingImageBytes != null || pendingFilePath.trim().isNotEmpty;
  bool get usesExternalUrl => !hasPendingUpload && _primaryUrl.isNotEmpty;
  String get _primaryUrl => isImage ? imageUrl.trim() : videoUrl.trim();

  Uint8List? get previewBytes {
    final preferred = previewImageData.trim();
    if (preferred.isNotEmpty) {
      final decoded = _decodeDataUri(preferred);
      if (decoded != null) {
        return decoded;
      }
    }
    final legacy = imageData.trim();
    if (legacy.isEmpty) {
      return null;
    }
    return _decodeDataUri(legacy);
  }

  GuideMediaAsset toAsset() {
    return GuideMediaAsset(
      id: id,
      typeKey: typeKey,
      imageData: imageData,
      imageUrl: imageUrl,
      imageStoragePath: imageStoragePath,
      videoUrl: videoUrl.trim().isNotEmpty ? videoUrl : pendingFilePath,
      videoStoragePath: videoStoragePath,
      videoLabel: videoLabel,
      previewImageData: previewImageData,
    );
  }

  AdminMediaDraft copyWith({
    String? id,
    String? typeKey,
    String? imageData,
    String? imageUrl,
    String? imageStoragePath,
    String? videoUrl,
    String? videoStoragePath,
    String? videoLabel,
    String? previewImageData,
    Uint8List? pendingImageBytes,
    bool clearPendingImageBytes = false,
    String? pendingFilePath,
    String? pendingFileName,
    String? pendingContentType,
    int? pendingByteSize,
  }) {
    return AdminMediaDraft(
      id: id ?? this.id,
      typeKey: typeKey ?? this.typeKey,
      imageData: imageData ?? this.imageData,
      imageUrl: imageUrl ?? this.imageUrl,
      imageStoragePath: imageStoragePath ?? this.imageStoragePath,
      videoUrl: videoUrl ?? this.videoUrl,
      videoStoragePath: videoStoragePath ?? this.videoStoragePath,
      videoLabel: videoLabel ?? this.videoLabel,
      previewImageData: previewImageData ?? this.previewImageData,
      pendingImageBytes: clearPendingImageBytes
          ? null
          : (pendingImageBytes ?? this.pendingImageBytes),
      pendingFilePath: pendingFilePath ?? this.pendingFilePath,
      pendingFileName: pendingFileName ?? this.pendingFileName,
      pendingContentType: pendingContentType ?? this.pendingContentType,
      pendingByteSize: pendingByteSize ?? this.pendingByteSize,
    );
  }

  factory AdminMediaDraft.fromAsset(GuideMediaAsset asset) {
    return AdminMediaDraft(
      id: asset.id,
      typeKey: asset.typeKey,
      imageData: asset.imageData,
      imageUrl: asset.imageUrl,
      imageStoragePath: asset.imageStoragePath,
      videoUrl: asset.videoUrl,
      videoStoragePath: asset.videoStoragePath,
      videoLabel: asset.videoLabel,
      previewImageData: asset.previewImageData,
    );
  }

  static Uint8List? _decodeDataUri(String raw) {
    final value = raw.trim();
    if (value.isEmpty) {
      return null;
    }
    final base64Segment = value.startsWith('data:')
        ? value.split(',').last
        : value;
    try {
      return base64Decode(base64Segment);
    } on FormatException {
      return null;
    }
  }
}

class AdminAssetManagerCard extends StatelessWidget {
  const AdminAssetManagerCard({
    super.key,
    required this.assets,
    required this.isBusy,
    required this.busyLabel,
    required this.helperText,
    this.onAddImage,
    this.onAddVideo,
    required this.onEditAsset,
    required this.onRemoveAsset,
    this.accentColor = AppColors.adminPrimary,
    this.emptyLabel = 'Belum ada foto atau video.',
  });

  final List<AdminMediaDraft> assets;
  final bool isBusy;
  final String? busyLabel;
  final String helperText;
  final VoidCallback? onAddImage;
  final VoidCallback? onAddVideo;
  final ValueChanged<int> onEditAsset;
  final ValueChanged<int> onRemoveAsset;
  final Color accentColor;
  final String emptyLabel;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: AbsorbPointer(
            absorbing: isBusy,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (assets.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 18,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(1),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      emptyLabel,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                if (assets.isNotEmpty)
                  LayoutBuilder(
                    builder: (context, constraints) {
                      const spacing = 12.0;
                      final maxWidth = constraints.maxWidth;
                      final columnCount = maxWidth >= 900
                          ? 3
                          : maxWidth >= 540
                          ? 2
                          : 1;
                      final tileWidth =
                          (maxWidth - ((columnCount - 1) * spacing)) /
                          columnCount;
                      return Wrap(
                        spacing: spacing,
                        runSpacing: spacing,
                        children: [
                          for (var index = 0; index < assets.length; index++)
                            SizedBox(
                              width: tileWidth,
                              child: _AdminAssetEditorTile(
                                asset: assets[index],
                                index: index,
                                accentColor: accentColor,
                                onEditAsset: onEditAsset,
                                onRemove: onRemoveAsset,
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (onAddImage != null)
                      Expanded(
                        child: AppSecondaryButton(
                          label: 'Tambah Foto',
                          icon: Icons.photo_library_outlined,
                          foregroundColor: accentColor,
                          borderColor: accentColor.withValues(
                            alpha: 0.55,
                          ),
                          verticalPadding: 14,
                          onPressed: isBusy ? null : onAddImage,
                        ),
                      ),
                    if (onAddImage != null && onAddVideo != null)
                      const SizedBox(width: 12),
                    if (onAddVideo != null)
                      Expanded(
                        child: AppSecondaryButton(
                          label: 'Tambah Video',
                          icon: Icons.video_library_outlined,
                          foregroundColor: accentColor,
                          borderColor: accentColor.withValues(
                            alpha: 0.55,
                          ),
                          verticalPadding: 14,
                          onPressed: isBusy ? null : onAddVideo,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  helperText,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (isBusy)
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
      ],
    );
  }
}

class _AdminAssetEditorTile extends StatelessWidget {
  const _AdminAssetEditorTile({
    required this.asset,
    required this.index,
    required this.accentColor,
    required this.onEditAsset,
    required this.onRemove,
  });

  final AdminMediaDraft asset;
  final int index;
  final Color accentColor;
  final ValueChanged<int> onEditAsset;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => openAdminMediaPreview(
              context,
              asset.toAsset(),
              accent: accentColor,
            ),
            borderRadius: BorderRadius.circular(14),
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: GuideMediaThumbnail(
                      accent: accentColor,
                      memoryBytes: asset.previewBytes,
                      networkUrl: asset.isImage ? asset.imageUrl.trim() : null,
                      isVideo: asset.isVideo,
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          asset.isImage
                              ? Icons.photo_outlined
                              : Icons.play_circle_outline_rounded,
                          size: 15,
                          color: accentColor,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          asset.isImage ? 'Foto' : 'Video',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: accentColor,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Tooltip(
                    message: 'Hapus aset',
                    child: InkWell(
                      onTap: () => onRemove(index),
                      borderRadius: BorderRadius.circular(999),
                      child: Ink(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.94),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.danger.withValues(alpha: 0.20),
                          ),
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            asset.isImage
                ? 'Foto siap dipakai'
                : 'Video siap dipakai',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            _assetDescription(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: AppSecondaryButton(
              label: asset.isImage ? 'Ubah Foto' : 'Ubah Video',
              icon: Icons.edit_outlined,
              foregroundColor: accentColor,
              borderColor: accentColor.withValues(alpha: 0.55),
              verticalPadding: 12,
              onPressed: () => onEditAsset(index),
            ),
          ),
        ],
      ),
    );
  }

  String _assetDescription() {
    if (asset.isImage) {
      if (asset.hasPendingUpload) {
        return 'Foto lokal siap diunggah saat perubahan disimpan.';
      }
      if (asset.imageStoragePath.trim().isNotEmpty) {
        return 'Foto ini diambil dari layanan media aplikasi dan akan di-cache di perangkat pasien.';
      }
      return 'Foto ini akan diambil dari tautan luar dan di-cache di perangkat pasien.';
    }
    final label = asset.videoLabel.trim();
    if (label.isNotEmpty) {
      return label;
    }
    if (asset.hasPendingUpload) {
      return 'Video lokal siap diunggah saat perubahan disimpan.';
    }
    final uri = Uri.tryParse(asset.videoUrl);
    final host = uri?.host.trim() ?? '';
    if (host.isNotEmpty) {
      return 'Sumber video: $host';
    }
    return 'Video ini akan tampil langsung di konten pasien.';
  }
}

void openAdminMediaPreview(
  BuildContext context,
  GuideMediaAsset asset, {
  Color accent = AppColors.adminPrimary,
}) {
  if (asset.isImage && asset.previewImageBytes != null) {
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _AdminFullscreenImagePage.memory(
          bytes: asset.previewImageBytes!,
        ),
      ),
    );
    return;
  }

  if (asset.isImage && asset.imageSource.isNotEmpty) {
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _AdminFullscreenImagePage.network(
          url: asset.imageSource,
        ),
      ),
    );
    return;
  }

  if (asset.isVideo && asset.hasVideoSource) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => GuideVideoPlayerSheet(
        title: 'Preview Video',
        videoUrl: asset.videoUrl,
        accent: accent,
      ),
    );
  }
}

class _AdminFullscreenImagePage extends StatefulWidget {
  const _AdminFullscreenImagePage.memory({required Uint8List bytes})
      : _bytes = bytes,
        _url = null;

  const _AdminFullscreenImagePage.network({required String url})
      : _url = url,
        _bytes = null;

  final Uint8List? _bytes;
  final String? _url;

  @override
  State<_AdminFullscreenImagePage> createState() => _AdminFullscreenImagePageState();
}

class _AdminFullscreenImagePageState extends State<_AdminFullscreenImagePage> {
  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final imageProvider = widget._bytes != null
        ? MemoryImage(widget._bytes!) as ImageProvider
        : NetworkImage(widget._url!);

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: PhotoView(
          imageProvider: imageProvider,
          minScale: PhotoViewComputedScale.contained,
          maxScale: PhotoViewComputedScale.covered * 4,
          initialScale: PhotoViewComputedScale.contained,
          backgroundDecoration: const BoxDecoration(color: Colors.black),
          loadingBuilder: (context, event) => const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
          errorBuilder: (context, error, stackTrace) => const Center(
            child: Icon(Icons.broken_image_outlined, size: 64, color: Colors.white38),
          ),
        ),
      ),
    );
  }
}
