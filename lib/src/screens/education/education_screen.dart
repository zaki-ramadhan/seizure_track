import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../data/app_content.dart';
import '../../state/app_content_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/content_cards.dart';
import '../../widgets/guide_media_widgets.dart';
import '../../widgets/guide_video_player_sheet.dart';
import '../../widgets/guide_embedded_video_player.dart';
import '../dashboard/dashboard_screen.dart';

class EducationScreen extends StatelessWidget {
  const EducationScreen({super.key});

  static const routeName = '/education';
  static const _educationImagePath = 'assets/img/febrile-convulsion.png';

  @override
  Widget build(BuildContext context) {
    final content = AppContentScope.of(context);
    final topics = content.primaryEducationTopics;

    if (topics.isEmpty) {
      return AppShell(
        title: 'Edukasi',
        bottomTab: AppBottomTab.education,
        fallbackRoute: DashboardScreen.routeName,
        child: const Center(
          child: AppEmptyState(
            message: 'Belum ada konten edukasi kejang demam.',
          ),
        ),
      );
    }

    return DefaultTabController(
      length: topics.length,
      child: AppShell(
        title: 'Edukasi',
        bottomTab: AppBottomTab.education,
        fallbackRoute: DashboardScreen.routeName,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.health_and_safety_outlined,
                        color: AppColors.primary,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kejang Demam',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Materi singkat untuk membantu orang tua memahami kondisi dan langkah awal penanganan.',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              labelPadding: const EdgeInsets.symmetric(horizontal: 16),
              dividerColor: AppColors.border,
              indicatorColor: AppColors.primary,
              indicatorWeight: 2.2,
              labelColor: AppColors.textPrimary,
              unselectedLabelColor: AppColors.textSecondary,
              labelStyle: const TextStyle(fontWeight: FontWeight.w700),
              tabs: topics.map((topic) => Tab(text: topic.tabLabel)).toList(),
            ),
            Expanded(
              child: TabBarView(
                children: topics
                    .map(
                      (topic) => ListView(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                        children: [
                          if (topic.videoAssets.isEmpty && topic.imageAssets.isEmpty)
                            Container(
                              height: 240,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF5FAFC),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Align(
                                alignment: const Alignment(0, 0.8),
                                child: Image.asset(
                                  _educationImagePath,
                                  width: 220,
                                  height: 220,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            )
                          else ...[
                            // Render all custom videos if present
                            for (final video in topic.videoAssets)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: EducationTopicVideoPlayer(
                                  videoUrl: video.videoUrl,
                                  topicIndex: topics.indexOf(topic),
                                  previewImageBytes: video.previewImageBytes,
                                ),
                              ),
                            // Render all custom images if present
                            if (topic.imageAssets.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  const spacing = 12.0;
                                  final maxWidth = constraints.maxWidth;
                                  final columnCount = topic.imageAssets.length == 1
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
                                      for (final asset in topic.imageAssets)
                                        SizedBox(
                                          width: tileWidth,
                                          child: _EducationMediaTile(
                                            asset: asset,
                                            onTap: () => _openEducationMediaPreview(context, asset),
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                            ],
                          ],
                          const SizedBox(height: 18),
                          Text(
                            topic.title,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            topic.description,
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  height: 1.55,
                                  color: AppColors.textPrimary,
                                ),
                          ),
                          const SizedBox(height: 18),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceMuted,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  topic.highlightTitle,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 14),
                                ...topic.bullets.map(
                                  (bullet) => Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Padding(
                                          padding: EdgeInsets.only(top: 5),
                                          child: Icon(
                                            Icons.circle,
                                            size: 7,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            bullet,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyMedium
                                                ?.copyWith(
                                                  color: AppColors.textPrimary,
                                                  height: 1.45,
                                                ),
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
                    )
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EducationTopicVideoPlayer extends StatefulWidget {
  const EducationTopicVideoPlayer({
    super.key,
    required this.videoUrl,
    required this.topicIndex,
    this.previewImageBytes,
  });

  final String videoUrl;
  final int topicIndex;
  final Uint8List? previewImageBytes;

  @override
  State<EducationTopicVideoPlayer> createState() => _EducationTopicVideoPlayerState();
}

class _EducationTopicVideoPlayerState extends State<EducationTopicVideoPlayer> {
  TabController? _tabController;
  bool _isActive = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final newController = DefaultTabController.of(context);
    if (newController != _tabController) {
      _tabController?.removeListener(_handleTabChange);
      _tabController = newController;
      _tabController?.addListener(_handleTabChange);
      _handleTabChange();
    }
  }

  @override
  void dispose() {
    _tabController?.removeListener(_handleTabChange);
    super.dispose();
  }

  void _handleTabChange() {
    if (_tabController == null) return;
    final active = _tabController!.index == widget.topicIndex;
    if (active != _isActive) {
      setState(() {
        _isActive = active;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return GuideEmbeddedVideoPlayer(
      videoUrl: widget.videoUrl,
      accent: AppColors.primary,
      isActive: _isActive,
      autoplay: false,
      previewImageBytes: widget.previewImageBytes,
    );
  }
}

void _openEducationMediaPreview(BuildContext context, GuideMediaAsset asset) {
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
        title: 'Video Materi',
        videoUrl: asset.videoUrl,
        accent: AppColors.primary,
      ),
    );
  }
}

class _EducationMediaTile extends StatelessWidget {
  const _EducationMediaTile({
    required this.asset,
    required this.onTap,
  });

  final GuideMediaAsset asset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const accent = AppColors.primary;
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
