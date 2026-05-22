import 'package:flutter_cache_manager/flutter_cache_manager.dart';

class GuideVideoCacheManager {
  GuideVideoCacheManager._();

  static const _cacheKey = 'guideVideoCache';

  static final CacheManager instance = CacheManager(
    Config(
      _cacheKey,
      stalePeriod: const Duration(days: 14),
      maxNrOfCacheObjects: 24,
    ),
  );
}
