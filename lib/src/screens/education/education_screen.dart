import 'package:flutter/material.dart';

import '../../data/app_content.dart';
import '../../state/app_content_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/content_cards.dart';
import '../../widgets/guide_media_widgets.dart';
import '../../widgets/guide_embedded_video_player.dart';
import '../dashboard/dashboard_screen.dart';

class EducationScreen extends StatefulWidget {
  const EducationScreen({super.key});

  static const routeName = '/education';
  static const _educationImagePath = 'assets/img/febrile-convulsion.png';

  @override
  State<EducationScreen> createState() => _EducationScreenState();
}

class _EducationScreenState extends State<EducationScreen> with SingleTickerProviderStateMixin {
  TabController? _tabController;
  int _activeIndex = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final topics = AppContentScope.of(context).primaryEducationTopics;
    if (_tabController == null || _tabController!.length != topics.length) {
      _tabController?.removeListener(_handleTabSelection);
      _tabController?.dispose();
      _tabController = TabController(
        length: topics.length,
        vsync: this,
        initialIndex: _activeIndex < topics.length ? _activeIndex : 0,
      );
      _tabController!.addListener(_handleTabSelection);
    }
  }

  void _handleTabSelection() {
    if (_tabController != null && _tabController!.index != _activeIndex) {
      setState(() {
        _activeIndex = _tabController!.index;
      });
    }
  }

  @override
  void dispose() {
    _tabController?.removeListener(_handleTabSelection);
    _tabController?.dispose();
    super.dispose();
  }

  void _openMediaPreview(BuildContext context, GuideMediaAsset asset) {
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
    }
  }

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

    // Determine what visual element to show in the stationary top card based on active tab topic assets
    final activeTopic = topics[_activeIndex];
    final customVideoAssets = activeTopic.displayMediaAssets
        .where((item) => item.isVideo && item.hasVideoSource)
        .toList();
    final customImageAssets = activeTopic.displayMediaAssets
        .where((item) => item.isImage && item.hasImageSource)
        .toList();

    Widget mediaWidget;
    if (customVideoAssets.isNotEmpty) {
      mediaWidget = GuideEmbeddedVideoPlayer(
        videoUrl: customVideoAssets.first.videoUrl,
        accent: AppColors.primary,
        isActive: true,
        autoplay: false,
        previewImageBytes: customVideoAssets.first.previewImageBytes,
      );
    } else if (customImageAssets.isNotEmpty) {
      final imgAsset = customImageAssets.first;
      mediaWidget = InkWell(
        onTap: () => _openMediaPreview(context, imgAsset),
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          decoration: BoxDecoration(
            color: const Color(0xFFF5FAFC),
            borderRadius: BorderRadius.circular(14),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: GuideMediaThumbnail(
                accent: AppColors.primary,
                memoryBytes: imgAsset.previewImageBytes,
                networkUrl: imgAsset.imageSource,
                isVideo: false,
              ),
            ),
          ),
        ),
      );
    } else {
      // Default fallback illustrative photo card
      mediaWidget = Container(
        height: 200,
        width: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFFF5FAFC),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Align(
          alignment: const Alignment(0, 0.8),
          child: Image.asset(
            EducationScreen._educationImagePath,
            width: 180,
            height: 180,
            fit: BoxFit.contain,
          ),
        ),
      );
    }

    return AppShell(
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
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: mediaWidget,
          ),
          TabBar(
            controller: _tabController,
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
              controller: _tabController,
              children: topics
                  .map(
                    (topic) => ListView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                      children: [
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
    );
  }
}
