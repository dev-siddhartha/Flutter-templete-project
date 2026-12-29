import 'package:flutter_cache_manager/flutter_cache_manager.dart';

abstract interface class PublicImageRepository {
  BaseCacheManager get cacheManager;
  bool allowsUrl(String url);
}
