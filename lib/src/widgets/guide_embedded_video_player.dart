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

class GuideEmbeddedVideoPlayer extends StatefulWidget {
  const GuideEmbeddedVideoPlayer({
    super.key,
    required this.videoUrl,
    this.accent = AppColors.primary,
    this.isActive = true,
    this.autoplay = true,
    this.previewImageBytes,
  });

  final String videoUrl;
  final Color accent;
  final bool isActive;
  final bool autoplay;
  final Uint8List? previewImageBytes;

  @override
  State<GuideEmbeddedVideoPlayer> createState() => _GuideEmbeddedVideoPlayerState();
}

class _GuideEmbeddedVideoPlayerState extends State<GuideEmbeddedVideoPlayer> {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  Future<void>? _prepareFuture;
  double? _downloadProgress;
  bool _isDisposed = false;
  bool _isDownloading = false;

  @override
  void initState() {
    super.initState();
    if (widget.isActive && widget.autoplay) {
      _prepareFuture = _preparePlayer();
    }
  }

  @override
  void didUpdateWidget(covariant GuideEmbeddedVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) {
      if (widget.isActive) {
        if (_prepareFuture == null) {
          if (widget.autoplay) {
            setState(() {
              _prepareFuture = _preparePlayer();
            });
          }
        } else {
          _chewieController?.play();
        }
      } else {
        _chewieController?.pause();
      }
    }
  }

  Future<void> _preparePlayer() async {
    VideoPlayerController controller;
    FileInfo? fileInfo;
    if (!kIsWeb) {
      try {
        fileInfo = await GuideVideoCacheManager.instance.getFileFromCache(widget.videoUrl);
      } catch (_) {}
    }

    if (fileInfo != null) {
      _isDownloading = false;
      controller = VideoPlayerController.file(File(fileInfo.file.path));
    } else {
      _isDownloading = true;
      if (mounted) {
        setState(() {});
      }
      controller = await _buildVideoController(widget.videoUrl);
    }

    if (_isDisposed) {
      await controller.dispose();
      return;
    }
    await controller.initialize();
    await controller.setLooping(false);
    
    if (_isDisposed) {
      await controller.dispose();
      return;
    }

    _videoController = controller;
    _chewieController = ChewieController(
      videoPlayerController: controller,
      autoPlay: widget.isActive,
      looping: false,
      allowMuting: true,
      allowFullScreen: true,
      showControlsOnInitialize: false,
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
          border: Border.all(color: AppColors.border),
        ),
        alignment: Alignment.center,
        child: Text(
          'Video belum bisa diputar saat ini. Periksa koneksi atau pastikan tautannya valid.',
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: AppColors.textSecondary),
          textAlign: TextAlign.center,
        ),
      ),
    );

    if (mounted) {
      setState(() {});
    }
  }

  Future<VideoPlayerController> _buildVideoController(String url) async {
    if (kIsWeb) {
      return VideoPlayerController.networkUrl(Uri.parse(url));
    }

    try {
      await for (final response in GuideVideoCacheManager.instance.getFileStream(
        url,
        withProgress: true,
      )) {
        if (_isDisposed || !mounted) {
          break;
        }
        if (response is DownloadProgress) {
          final total = response.totalSize;
          final progress = total == null || total <= 0
              ? null
              : response.downloaded / total;
          if (mounted) {
            setState(() {
              _downloadProgress = progress;
            });
          }
          continue;
        }
        if (response is FileInfo) {
          if (mounted) {
            setState(() {
              _downloadProgress = 1;
            });
          }
          return VideoPlayerController.file(File(response.file.path));
        }
      }
    } catch (_) {
      // Fallback to network directly if cache fails
    }

    return VideoPlayerController.networkUrl(Uri.parse(url));
  }

  @override
  void dispose() {
    _isDisposed = true;
    _chewieController?.dispose();
    unawaited(_videoController?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: _prepareFuture == null
            ? Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _prepareFuture = _preparePlayer();
                    });
                  },
                  child: GuideMediaThumbnail(
                    accent: widget.accent,
                    memoryBytes: widget.previewImageBytes,
                    isVideo: true,
                  ),
                ),
              )
            : FutureBuilder<void>(
                future: _prepareFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done ||
                      _chewieController == null) {
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        const GuideMediaLoadingSkeleton(),
                        if (_isDownloading)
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
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    _downloadProgress == null
                                        ? 'Menghubungkan...'
                                        : 'Mengunduh: ${(_downloadProgress! * 100).toStringAsFixed(0)}%',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    );
                  }
                  return Chewie(controller: _chewieController!);
                },
              ),
      ),
    );
  }
}
