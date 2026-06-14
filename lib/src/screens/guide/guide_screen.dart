import 'package:flutter/material.dart';

import '../../data/app_content.dart';
import '../../state/app_content_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/content_cards.dart';
import '../../widgets/guide_media_widgets.dart';
import '../../widgets/guide_video_player_sheet.dart';
import '../education/education_screen.dart';

import '../../widgets/guide_embedded_video_player.dart';

Color _guideAccentForNumber(int number) {
  // Lerp from primaryDark (deep blue) to secondary (vibrant teal) across 7 steps
  final t = (number - 1).clamp(0, 6) / 6.0;
  return Color.lerp(AppColors.primaryDark, AppColors.secondary, t) ?? AppColors.primary;
}

class GuideScreen extends StatefulWidget {
  const GuideScreen({super.key});

  static const routeName = '/guide';

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<GuideScreen> {
  String? _expandedStepId;
  bool _didSeedInitialExpandedStep = false;

  void _syncExpandedSteps(List<GuideStep> steps) {
    if (steps.isEmpty) return;
    final validIds = steps.map((step) => step.id).toSet();
    if (_expandedStepId != null && !validIds.contains(_expandedStepId)) {
      _expandedStepId = null;
    }
    if (!_didSeedInitialExpandedStep && steps.isNotEmpty) {
      _expandedStepId = steps.first.id;
      _didSeedInitialExpandedStep = true;
    }
  }

  void _toggleStep(String stepId) {
    setState(() {
      if (_expandedStepId == stepId) {
        _expandedStepId = null;
      } else {
        _expandedStepId = stepId;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final content = AppContentScope.of(context);
    final steps = content.primaryGuideSteps;
    _syncExpandedSteps(steps);

    if (steps.isEmpty) {
      return AppShell(
        title: 'Panduan Darurat',
        bottomTab: AppBottomTab.education,
        fallbackRoute: EducationScreen.routeName,
        child: const Center(
          child: AppEmptyState(
            message: 'Belum ada panduan darurat kejang demam.',
          ),
        ),
      );
    }

    return AppShell(
      title: 'Panduan Darurat',
      bottomTab: AppBottomTab.education,
      fallbackRoute: EducationScreen.routeName,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        itemCount: steps.length + 1,
        separatorBuilder: (context, index) =>
            SizedBox(height: index == 0 ? 16 : 12),
        itemBuilder: (context, index) {
          if (index == 0) {
            return const _GuideHeader();
          }

          final step = steps[index - 1];
          return _GuideStepCard(
            step: step,
            isExpanded: _expandedStepId == step.id,
            onToggle: () => _toggleStep(step.id),
          );
        },
      ),
    );
  }
}

class _GuideHeader extends StatelessWidget {
  const _GuideHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionCard(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Langkah Penanganan Pertama Kejang Demam',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Ikuti langkah berikut secara berurutan agar penanganan awal tetap aman dan jelas.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.favorite_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TETAP TENANG',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Jangan panik agar Anda dapat berpikir dengan jernih dan melakukan langkah pertolongan selanjutnya dengan tepat.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.primaryDark.withValues(alpha: 0.85),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GuideStepCard extends StatelessWidget {
  const _GuideStepCard({
    required this.step,
    required this.isExpanded,
    required this.onToggle,
  });

  final GuideStep step;
  final bool isExpanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final accent = _guideAccentForNumber(step.number);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isExpanded ? accent.withValues(alpha: 0.28) : AppColors.border,
        ),
        boxShadow: [
          BoxShadow(
            color: isExpanded
                ? accent.withValues(alpha: 0.08)
                : const Color(0x0D17324D),
            blurRadius: isExpanded ? 18 : 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: onToggle,
              borderRadius: BorderRadius.circular(22),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${step.number}',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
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
                            step.title,
                            maxLines: isExpanded ? 3 : 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  height: 1.28,
                                ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    AnimatedRotation(
                      turns: isExpanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 220),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.10),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: accent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(22),
              ),
              child: AnimatedCrossFade(
                duration: const Duration(milliseconds: 220),
                sizeCurve: Curves.easeOutCubic,
                crossFadeState: isExpanded
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                firstChild: const SizedBox(width: double.infinity),
                secondChild: isExpanded
                    ? _GuideStepDetails(step: step, accent: accent)
                    : const SizedBox(width: double.infinity),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuideStepDetails extends StatelessWidget {
  const _GuideStepDetails({required this.step, required this.accent});

  final GuideStep step;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final videoAssets = step.videoAssets;
    final imageAssets = step.imageAssets;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(width: double.infinity, height: 1, color: AppColors.border),
          if (step.description.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              step.description,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          ],
          if (videoAssets.isNotEmpty) ...[
            const SizedBox(height: 14),
            GuideEmbeddedVideoPlayer(
              videoUrl: videoAssets.first.videoUrl,
              accent: accent,
              isActive: true,
            ),
          ],
          if (imageAssets.isNotEmpty) ...[
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                const spacing = 12.0;
                final maxWidth = constraints.maxWidth;
                final columnCount = imageAssets.length == 1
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
                    for (final asset in imageAssets)
                      SizedBox(
                        width: tileWidth,
                        child: _GuideMediaTile(
                          asset: asset,
                          accent: accent,
                          onTap: () => _openGuideMediaPreview(context, asset),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

void _openGuideMediaPreview(BuildContext context, GuideMediaAsset asset) {
  if (asset.isImage && asset.previewImageBytes != null) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(20),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: InteractiveViewer(
            minScale: 0.8,
            maxScale: 3,
            child: Image.memory(
              asset.previewImageBytes!,
              fit: BoxFit.contain,
              gaplessPlayback: true,
            ),
          ),
        ),
      ),
    );
    return;
  }

  if (asset.isImage && asset.imageSource.isNotEmpty) {
    showDialog<void>(
      context: context,
      builder: (context) =>
          GuideMediaNetworkImageDialog(imageUrl: asset.imageSource),
    );
    return;
  }

  if (asset.isVideo && asset.videoUrl.trim().isNotEmpty) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => GuideVideoPlayerSheet(
        title: 'Video Panduan',
        videoUrl: asset.videoUrl,
        accent: AppColors.primary,
      ),
    );
  }
}

class _GuideMediaTile extends StatelessWidget {
  const _GuideMediaTile({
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
