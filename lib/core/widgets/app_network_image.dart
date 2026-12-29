import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_template/core/images/public_image_repository.dart';
import 'package:flutter_template/core/utils/app_imports.dart';

class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
  });

  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final images = context.read<PublicImageRepository>();
    if (!images.allowsUrl(imageUrl)) {
      return _placeholder(context, loading: false);
    }

    final ratio = MediaQuery.devicePixelRatioOf(context);
    final image = CachedNetworkImage(
      imageUrl: imageUrl,
      cacheManager: images.cacheManager,
      width: width,
      height: height,
      fit: fit,
      memCacheWidth: width == null
          ? null
          : (width! * ratio).round().clamp(1, 4096),
      memCacheHeight: height == null
          ? null
          : (height! * ratio).round().clamp(1, 4096),
      placeholder: (context, _) => _placeholder(context, loading: true),
      errorWidget: (context, _, _) => _placeholder(context, loading: false),
    );
    return borderRadius == null
        ? image
        : ClipRRect(borderRadius: borderRadius!, child: image);
  }

  Widget _placeholder(BuildContext context, {required bool loading}) =>
      SizedBox(
        width: width,
        height: height,
        child: ColoredBox(
          color: context.slds.colors.surfaceCard,
          child: Center(
            child: loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(),
                  )
                : Icon(
                    Icons.broken_image_outlined,
                    color: context.slds.colors.textSecondary,
                  ),
          ),
        ),
      );
}
