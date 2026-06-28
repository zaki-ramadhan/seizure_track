import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';

import '../../data/app_content.dart';
import '../../state/app_content_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/content_cards.dart';
import '../../widgets/guide_media_widgets.dart';
import '../../widgets/guide_embedded_video_player.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../dashboard/dashboard_screen.dart';

class EducationScreen extends StatelessWidget {
  const EducationScreen({super.key});

  static const routeName = '/education';
  static const _educationImagePath = 'assets/img/febrile-convulsion.png';

  @override
  Widget build(BuildContext context) {
    final content = AppContentScope.of(context);
    final rawTopics = content.primaryEducationTopics;
    final topics = rawTopics.where((t) => t.id != 'global-video').toList();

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

    final showTabs = topics.length > 1;

    final headerInfoCard = Padding(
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
    );

    if (showTabs) {
      final tabController = DefaultTabController(
        length: topics.length,
        child: AppShell(
          title: 'Edukasi',
          bottomTab: AppBottomTab.education,
          fallbackRoute: DashboardScreen.routeName,
          child: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      headerInfoCard,
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _SliverTabBarDelegate(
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
                  ),
                ),
              ];
            },
            body: TabBarView(
              children: topics
                  .map((topic) => _buildTopicContent(context, topic, showTitle: true))
                  .toList(),
            ),
          ),
        ),
      );
      return tabController;
    }

    // If 1 topic only, a single scrollable ListView for the entire page body!
    final topic = topics.first;
    return AppShell(
      title: 'Edukasi',
      bottomTab: AppBottomTab.education,
      fallbackRoute: DashboardScreen.routeName,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          headerInfoCard,
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: _UnifiedVideoSection(
              videoAssets: topics.first.videoAssets,
              educationImagePath: _educationImagePath,
            ),
          ),
          if (topic.title.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
              child: Text(
                topic.title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ),
          ] else
            const SizedBox(height: 20),
          if (topic.imageAssets.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  for (int i = 0; i < topic.imageAssets.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _EducationPosterCard(
                        asset: topic.imageAssets[i],
                        onTap: () => _openPosterGallery(
                          context,
                          assets: topic.imageAssets,
                          initialIndex: i,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ] else ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 54, horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7FAFC),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFE8EEF2),
                    width: 1,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.photo_library_outlined,
                      size: 40,
                      color: AppColors.textSecondary.withValues(alpha: 0.65),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Belum ada poster edukasi untuk topik ini.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTopicContent(BuildContext context, EducationTopic topic, {required bool showTitle}) {
    final videoSection = Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 12),
      child: _UnifiedVideoSection(
        videoAssets: topic.videoAssets,
        educationImagePath: _educationImagePath,
      ),
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        videoSection,
        if (showTitle && topic.title.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text(
            topic.title,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 14),
        ],
        if (topic.imageAssets.isNotEmpty) ...[
          for (int i = 0; i < topic.imageAssets.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _EducationPosterCard(
                asset: topic.imageAssets[i],
                onTap: () => _openPosterGallery(
                  context,
                  assets: topic.imageAssets,
                  initialIndex: i,
                ),
              ),
            ),
        ] else ...[
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 54, horizontal: 16),
            decoration: BoxDecoration(
              color: const Color(0xFFF7FAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFFE8EEF2),
                width: 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.photo_library_outlined,
                  size: 40,
                  color: AppColors.textSecondary.withValues(alpha: 0.65),
                ),
                const SizedBox(height: 12),
                Text(
                  'Belum ada poster edukasi untuk topik ini.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
              ],
            ),
          ),
        ],
      ],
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

void _openPosterGallery(
  BuildContext context, {
  required List<GuideMediaAsset> assets,
  required int initialIndex,
}) {
  final imageAssets = assets.where((a) => a.isImage).toList();
  if (imageAssets.isEmpty) return;
  final clampedIndex = initialIndex.clamp(0, imageAssets.length - 1);
  Navigator.push<void>(
    context,
    PageRouteBuilder(
      fullscreenDialog: true,
      opaque: false,
      barrierColor: Colors.black,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (context, animation, secondaryAnimation) => _PosterGalleryPage(
        assets: imageAssets,
        initialIndex: clampedIndex,
      ),
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
}


class _EducationPosterCard extends StatelessWidget {
  const _EducationPosterCard({
    required this.asset,
    required this.onTap,
  });

  final GuideMediaAsset asset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (asset.previewImageBytes != null && asset.previewImageBytes!.isNotEmpty)
              Image.memory(
                asset.previewImageBytes!,
                fit: BoxFit.fitWidth,
                gaplessPlayback: true,
              )
            else if (asset.imageSource.trim().isNotEmpty)
              CachedNetworkImage(
                imageUrl: asset.imageSource.trim(),
                fit: BoxFit.fitWidth,
                placeholder: (context, url) => const AspectRatio(
                  aspectRatio: 16 / 9,
                  child: GuideMediaLoadingSkeleton(),
                ),
                errorWidget: (context, url, error) => const AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Center(
                    child: Icon(Icons.broken_image_outlined, size: 32, color: AppColors.textSecondary),
                  ),
                ),
              )
            else
              const AspectRatio(
                aspectRatio: 16 / 9,
                child: Center(
                  child: Icon(Icons.image_outlined, size: 32, color: AppColors.textSecondary),
                ),
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: AppColors.surfaceMuted,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Sentuh untuk memperbesar',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                  const Icon(
                    Icons.zoom_in_rounded,
                    size: 18,
                    color: AppColors.primary,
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

class _UnifiedVideoSection extends StatelessWidget {
  const _UnifiedVideoSection({
    required this.videoAssets,
    required this.educationImagePath,
  });

  final List<GuideMediaAsset> videoAssets;
  final String educationImagePath;

  @override
  Widget build(BuildContext context) {
    if (videoAssets.isEmpty) {
      return Container(
        height: 240,
        decoration: BoxDecoration(
          color: const Color(0xFFF5FAFC),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Align(
          alignment: const Alignment(0, 0.8),
          child: Image.asset(
            educationImagePath,
            width: 220,
            height: 220,
            fit: BoxFit.contain,
          ),
        ),
      );
    }

    final video = videoAssets.first;
    return GuideEmbeddedVideoPlayer(
      videoUrl: video.videoUrl,
      accent: AppColors.primary,
      isActive: true,
      autoplay: false,
      previewImageBytes: video.previewImageBytes,
    );
  }
}

class _SliverTabBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverTabBarDelegate(this.tabBar);

  final TabBar tabBar;

  @override
  double get minExtent => tabBar.preferredSize.height;
  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overridesHeader) {
    return Container(
      color: Colors.white,
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverTabBarDelegate oldDelegate) {
    return false;
  }
}

class _PosterGalleryPage extends StatefulWidget {
  const _PosterGalleryPage({
    required this.assets,
    required this.initialIndex,
  });

  final List<GuideMediaAsset> assets;
  final int initialIndex;

  @override
  State<_PosterGalleryPage> createState() => _PosterGalleryPageState();
}

class _PosterGalleryPageState extends State<_PosterGalleryPage> {
  late int _currentIndex;
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    _pageController.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  ImageProvider _providerFor(GuideMediaAsset asset) {
    if (asset.previewImageBytes != null) {
      return MemoryImage(asset.previewImageBytes!);
    }
    return NetworkImage(asset.imageSource);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PhotoViewGallery.builder(
            pageController: _pageController,
            itemCount: widget.assets.length,
            onPageChanged: (i) => setState(() => _currentIndex = i),
            scrollPhysics: const BouncingScrollPhysics(),
            backgroundDecoration: const BoxDecoration(color: Colors.black),
            builder: (context, index) {
              final asset = widget.assets[index];
              return PhotoViewGalleryPageOptions(
                imageProvider: _providerFor(asset),
                minScale: PhotoViewComputedScale.contained,
                maxScale: PhotoViewComputedScale.covered * 4,
                initialScale: PhotoViewComputedScale.contained,
                errorBuilder: (context, error, stackTrace) => const Center(
                  child: Icon(Icons.broken_image_outlined, size: 64, color: Colors.white38),
                ),
              );
            },
            loadingBuilder: (context, event) => const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
          ),
          // Top bar: close button + counter
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: [
                    ClipOval(
                      child: Material(
                        color: Colors.black54,
                        child: IconButton(
                          icon: const Icon(Icons.close_rounded, color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (widget.assets.length > 1)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_currentIndex + 1} / ${widget.assets.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
