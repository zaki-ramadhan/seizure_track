import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class GuideMediaLoadingSkeleton extends StatefulWidget {
  const GuideMediaLoadingSkeleton({
    super.key,
    this.borderRadius = const BorderRadius.all(Radius.circular(18)),
  });

  final BorderRadius borderRadius;

  @override
  State<GuideMediaLoadingSkeleton> createState() =>
      _GuideMediaLoadingSkeletonState();
}

class _GuideMediaLoadingSkeletonState extends State<GuideMediaLoadingSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.42, end: 0.88).animate(_controller),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFFDDE5F0),
          borderRadius: widget.borderRadius,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class GuideMediaThumbnail extends StatelessWidget {
  const GuideMediaThumbnail({
    super.key,
    required this.accent,
    this.memoryBytes,
    this.networkUrl,
    this.isVideo = false,
    this.borderRadius = const BorderRadius.all(Radius.circular(18)),
  });

  final Color accent;
  final Uint8List? memoryBytes;
  final String? networkUrl;
  final bool isVideo;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    Widget child;
    if (memoryBytes != null && memoryBytes!.isNotEmpty) {
      child = Image.memory(
        memoryBytes!,
        width: double.infinity,
        fit: BoxFit.cover,
        gaplessPlayback: true,
      );
    } else if ((networkUrl ?? '').trim().isNotEmpty) {
      child = CachedNetworkImage(
        imageUrl: networkUrl!.trim(),
        width: double.infinity,
        fit: BoxFit.cover,
        placeholder: (context, url) => const GuideMediaLoadingSkeleton(),
        errorWidget: (context, url, error) =>
            _GuideMediaFallback(accent: accent, isVideo: isVideo),
      );
    } else {
      child = _GuideMediaFallback(accent: accent, isVideo: isVideo);
    }

    return ClipRRect(
      borderRadius: borderRadius,
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          if (isVideo)
            Container(
              color: Colors.black.withValues(alpha: 0.10),
              alignment: Alignment.center,
              child: Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.42),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 34,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _GuideMediaFallback extends StatelessWidget {
  const _GuideMediaFallback({required this.accent, required this.isVideo});

  final Color accent;
  final bool isVideo;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: accent.withValues(alpha: 0.12)),
      child: Center(
        child: Icon(
          isVideo ? Icons.play_circle_fill_rounded : Icons.photo_outlined,
          size: isVideo ? 46 : 38,
          color: accent,
        ),
      ),
    );
  }
}

class GuideMediaNetworkImageDialog extends StatelessWidget {
  const GuideMediaNetworkImageDialog({super.key, required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 3,
          child: CachedNetworkImage(
            imageUrl: imageUrl,
            fit: BoxFit.contain,
            placeholder: (context, url) => const AspectRatio(
              aspectRatio: 16 / 9,
              child: GuideMediaLoadingSkeleton(borderRadius: BorderRadius.zero),
            ),
            errorWidget: (context, url, error) => Container(
              padding: const EdgeInsets.all(24),
              color: Colors.white,
              child: Text(
                'Foto belum bisa dimuat. Periksa koneksi atau pastikan tautannya terbuka untuk umum.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
