import 'package:api_request_handler/api_request_handler.dart';
import 'package:flutter_template/core/images/public_image_download.dart';
import 'package:flutter_template/core/session/session_refresh_handler.dart';
import 'package:flutter_template/core/type_defs.dart';

export 'package:api_request_handler/api_request_handler.dart'
    show RequestMethod;

abstract interface class NetworkService {
  Future<void> initializeNetworkService({
    required SessionRefreshHandler sessionHandler,
  });

  FutureResult<JsonMap> apiRequest({
    required String endpoint,
    RequestMethod method = RequestMethod.get,
    Object? data,
    JsonMap? params,
    Map<String, String>? headers,
    String? contentType,
    bool requiresAuth = true,
    bool isThirdParty = false,
    String? thirdPartyBaseUrl,
    String? bearerToken,
  });

  bool allowsPublicImage(String url);
  FutureResult<PublicImageDownload> loadPublicImage(String url);
}
