import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_template/core/images/public_image_download.dart';
import 'package:flutter_template/core/images/public_image_repository.dart';
import 'package:flutter_template/core/services/network_service/network_service.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: PublicImageRepository)
class PublicImageRepositoryImpl implements PublicImageRepository {
  PublicImageRepositoryImpl(this._network);

  final NetworkService _network;

  @override
  late final BaseCacheManager cacheManager = CacheManager(
    Config(
      'public_images_v1',
      stalePeriod: const Duration(days: 1),
      maxNrOfCacheObjects: 100,
      fileService: _PublicImageFileService(_network),
    ),
  );

  @override
  bool allowsUrl(String url) => _network.allowsPublicImage(url);
}

class _PublicImageFileService extends FileService {
  _PublicImageFileService(this._network);
  final NetworkService _network;

  @override
  Future<FileServiceResponse> get(
    String url, {
    Map<String, String>? headers,
  }) async {
    final result = await _network.loadPublicImage(url);
    return result.fold(
      (failure) =>
          throw StateError('Public image failed: ${failure.code.name}'),
      _PublicImageResponse.new,
    );
  }
}

class _PublicImageResponse implements FileServiceResponse {
  const _PublicImageResponse(this._download);
  final PublicImageDownload _download;

  @override
  Stream<List<int>> get content => Stream.value(_download.bytes);
  @override
  int get contentLength => _download.bytes.length;
  @override
  int get statusCode => 200;
  @override
  DateTime get validTill => _download.validTill;
  @override
  String? get eTag => null;
  @override
  String get fileExtension => switch (_download.contentType.split(';').first) {
    'image/jpeg' => '.jpg',
    'image/png' => '.png',
    'image/gif' => '.gif',
    'image/webp' => '.webp',
    'image/bmp' => '.bmp',
    'image/avif' => '.avif',
    _ => '.img',
  };
}
