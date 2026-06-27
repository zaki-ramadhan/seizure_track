import 'dart:async';
import 'dart:io';

import 'package:chewie/chewie.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:video_player/video_player.dart';

import '../theme/app_colors.dart';
import '../utils/guide_media_cache_manager.dart';
import 'guide_media_widgets.dart';

class GuideVideoPlayerSheet extends StatefulWidget {
  const GuideVideoPlayerSheet({
    super.key,
    required this.title,
    required this.videoUrl,
    this.accent = AppColors.primary,
  });

  final String title;
  final String videoUrl;
  final Color accent;

  @override
  State<GuideVideoPlayerSheet> createState() => _GuideVideoPlayerSheetState();
}

class _GuideVideoPlayerSheetState extends State<GuideVideoPlayerSheet> {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  Future<void>? _prepareFuture;
  double? _downloadProgress;

  @override
  void initState() {
    super.initState();
    _prepareFuture = _preparePlayer();
  }

  Future<void> _preparePlayer() async {
    final controller = await _buildVideoController(widget.videoUrl);
    await controller.initialize();
    await controller.setLooping(false);
    _videoController = controller;
    _chewieController = ChewieController(
      videoPlayerController: controller,
      autoPlay: true,
      looping: false,
      allowMuting: true,
      allowFullScreen: true,
      materialProgressColors: ChewieProgressColors(
        playedColor: widget.accent,
        handleColor: widget.accent,
        backgroundColor: AppColors.border,
        bufferedColor: widget.accent.withValues(alpha: 0.22),
      ),
      placeholder: const AspectRatio(
        aspectRatio: 16 / 9,
        child: GuideMediaLoadingSkeleton(),
      ),
      errorBuilder: (context, errorMessage) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          'Video belum bisa diputar saat ini. Periksa koneksi atau pastikan tautannya adalah file video langsung yang publik.',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
      ),
    );
  }

  Future<VideoPlayerController> _buildVideoController(String url) async {
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      if (!kIsWeb && File(url).existsSync()) {
        setState(() {
          _downloadProgress = 1.0;
        });
        return VideoPlayerController.file(File(url));
      }
      return VideoPlayerController.networkUrl(Uri.parse(url));
    }

    if (kIsWeb) {
      return VideoPlayerController.networkUrl(Uri.parse(url));
    }

    await for (final response in GuideVideoCacheManager.instance.getFileStream(
      url,
      withProgress: true,
    )) {
      if (!mounted) {
        break;
      }
      if (response is DownloadProgress) {
        final total = response.totalSize;
        final progress = total == null || total <= 0
            ? null
            : response.downloaded / total;
        setState(() {
          _downloadProgress = progress;
        });
        continue;
      }
      if (response is FileInfo) {
        setState(() {
          _downloadProgress = 1;
        });
        return VideoPlayerController.file(File(response.file.path));
      }
    }

    return VideoPlayerController.networkUrl(Uri.parse(url));
  }

  @override
  void dispose() {
    unawaited(_videoController?.dispose());
    _chewieController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.title,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          FutureBuilder<void>(
            future: _prepareFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        const GuideMediaLoadingSkeleton(),
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              _downloadProgress == null
                                  ? 'Menyiapkan video...'
                                  : 'Mengunduh video ${(100 * _downloadProgress!).clamp(0, 100).round()}%',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              if (snapshot.hasError || _chewieController == null) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    'Video belum bisa diputar saat ini. Periksa koneksi atau pastikan tautannya adalah file video langsung yang publik.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                );
              }

              return ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: AspectRatio(
                  aspectRatio:
                      _videoController?.value.aspectRatio == null ||
                          _videoController!.value.aspectRatio == 0
                      ? 16 / 9
                      : _videoController!.value.aspectRatio,
                  child: Chewie(controller: _chewieController!),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
