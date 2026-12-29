import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:hive/hive.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:flutter_template/core/services/network_service/network_service.dart';
import 'package:flutter_template/core/services/network_service/api_request_deadline.dart';
import 'package:flutter_template/core/type_defs.dart';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_template/core/constants/environment_config.dart';
import 'package:flutter_template/core/model/failure_model.dart';
import 'package:flutter_template/core/services/network_service/network_service_impl.dart';
import 'package:flutter_template/core/session/session_store.dart';
import 'package:flutter_template/features/auth/data/auth_repository_impl.dart';
import 'package:flutter_template/features/auth/data/auth_session_service_impl.dart';
import 'package:flutter_template/features/auth/domain/auth_session_service.dart';
import 'package:flutter_template/core/session/session_tokens.dart';
import 'package:flutter_template/core/utils/secure_storage/secure_storage_service.dart';
import 'package:flutter_template/core/utils/shared_preferences/shared_prefs_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Storage extends Mock implements SecureStorageService {}

class _Preferences extends Mock implements SharedPrefsService {}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);
  final Future<ResponseBody> Function(RequestOptions) respond;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonResponse(int status, JsonMap body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

class _TestPaths extends PathProviderPlatform {
  _TestPaths(this.path);
  final String path;
  @override
  Future<String?> getApplicationDocumentsPath() async => "$path/docs";
  @override
  Future<String?> getApplicationCachePath() async => "$path/cache";
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temp;
  late PathProviderPlatform originalPaths;
  late SessionStore session;
  late NetworkServiceImpl network;
  late AuthSessionService sessionHandler;
  setUp(() async {
    temp = await Directory.systemTemp.createTemp("template_api_test_");
    await Directory("${temp.path}/docs").create();
    await Directory("${temp.path}/cache").create();
    originalPaths = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _TestPaths(temp.path);
    Hive.init(temp.path);
    await Hive.openBox<dynamic>("api_cache");
    final storage = _Storage();
    final preferences = _Preferences();
    when(
      () => storage.writeSecureData(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => storage.deleteSecureData(key: any(named: 'key')),
    ).thenAnswer((_) async {});
    when(
      () => preferences.removeKey(key: any(named: 'key')),
    ).thenAnswer((_) async {});
    session = SessionStore(storage, preferences);
    await session.save(
      SessionTokens(
        accessToken: 'example-access',
        refreshToken: 'example-refresh',
        expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 10)),
      ),
      session.generation,
    );
    network = NetworkServiceImpl(
      EnvironmentConfig.forTesting(
        appEnvironment: 'dev',
        baseUrl: 'https://api.example.com/',
        thirdPartyBaseUrl: 'https://external.example.com/v1/',
      ),
      session,
    );
    sessionHandler = AuthSessionServiceImpl(
      AuthRepositoryImpl(network),
      session,
    );
    await network.initializeNetworkService(sessionHandler: sessionHandler);
  });
  tearDown(() async {
    session.dispose();
    await Hive.close();
    PathProviderPlatform.instance = originalPaths;
    await temp.delete(recursive: true);
  });

  test('refuses absolute URLs and external hosts before transport', () async {
    final adapter = _Adapter((_) async => jsonResponse(200, {}));
    network.setAdapter(adapter);
    for (final endpoint in [
      'http://api.example.com/me',
      'https://other.example/me',
      '//other.example/me',
    ]) {
      final result = await network.apiRequest(endpoint: endpoint);
      expect(
        result.fold((failure) => failure.code, (_) => null),
        FailureCode.requestBlocked,
      );
    }
    expect(adapter.requests, isEmpty);
  });

  test(
    'third-party requests use the configured origin without app tokens',
    () async {
      final adapter = _Adapter((_) async => jsonResponse(200, {'ok': true}));
      network.setAdapter(
        adapter,
        thirdPartyBaseUrl: 'https://external.example.com/v1/',
      );

      final result = await network.apiRequest(
        endpoint: 'records',
        requiresAuth: false,
        isThirdParty: true,
      );

      expect(result.isRight(), isTrue);
      expect(
        adapter.requests.single.uri.origin,
        'https://external.example.com',
      );
      expect(adapter.requests.single.uri.path, '/v1/records');
      expect(
        adapter.requests.single.headers.containsKey('Authorization'),
        isFalse,
      );
      expect(adapter.requests.single.followRedirects, isFalse);
      expect(adapter.requests.single.connectTimeout, isNotNull);
      expect(adapter.requests.single.receiveTimeout, isNotNull);
      expect(adapter.requests.single.sendTimeout, isNotNull);
    },
  );

  test(
    'third-party requests reject unconfigured origins and auth requests',
    () async {
      final adapter = _Adapter((_) async => jsonResponse(200, {'ok': true}));
      network.setAdapter(
        adapter,
        thirdPartyBaseUrl: 'https://external.example.com/v1/',
      );

      final wrongOrigin = await network.apiRequest(
        endpoint: 'records',
        requiresAuth: false,
        isThirdParty: true,
        thirdPartyBaseUrl: 'https://attacker.example/steal/',
      );
      final authRequest = await network.apiRequest(
        endpoint: 'records',
        isThirdParty: true,
        thirdPartyBaseUrl: 'https://external.example.com/v1/',
      );

      expect(
        wrongOrigin.fold((failure) => failure.code, (_) => null),
        FailureCode.requestBlocked,
      );
      expect(
        authRequest.fold((failure) => failure.code, (_) => null),
        FailureCode.requestBlocked,
      );
      expect(adapter.requests, isEmpty);
    },
  );

  test(
    'a captured session token can only be forwarded to the consumer API',
    () async {
      final adapter = _Adapter((_) async => jsonResponse(200, {'ok': true}));
      network.setAdapter(adapter);

      final result = await network.apiRequest(
        endpoint: 'auth/logout',
        method: RequestMethod.post,
        requiresAuth: false,
        bearerToken: 'captured-access',
        data: {'refreshToken': 'captured-refresh'},
      );
      final blockedThirdParty = await network.apiRequest(
        endpoint: 'logout',
        method: RequestMethod.post,
        requiresAuth: false,
        isThirdParty: true,
        bearerToken: 'captured-access',
        data: {'refreshToken': 'captured-refresh'},
      );

      expect(result.isRight(), isTrue);
      expect(
        adapter.requests.single.headers['Authorization'],
        'Bearer captured-access',
      );
      expect(
        blockedThirdParty.fold((failure) => failure.code, (_) => null),
        FailureCode.requestBlocked,
      );
      expect(adapter.requests, hasLength(1));
    },
  );

  test(
    'uses the allowed HTTPS origin, no redirects and bounded requests',
    () async {
      final adapter = _Adapter((_) async => jsonResponse(200, {'ok': true}));
      network.setAdapter(adapter);
      expect(
        (await network.apiRequest(endpoint: 'auth/me')).getOrElse((_) => {}),
        {
          'data': {'ok': true},
        },
      );
      final request = adapter.requests.single;
      expect(request.uri.origin, 'https://api.example.com');
      expect(request.followRedirects, isFalse);
      expect(request.connectTimeout, isNotNull);
      expect(request.receiveTimeout, isNotNull);
      expect(request.sendTimeout, isNotNull);
      expect(request.headers['Authorization'], 'Bearer example-access');
      await network.apiRequest(
        endpoint: 'auth/login',
        method: RequestMethod.post,
        requiresAuth: false,
      );
      expect(
        adapter.requests.last.headers.containsKey('Authorization'),
        isFalse,
      );
    },
  );

  test(
    'concurrent unauthorized requests refresh once and retry with the new token',
    () async {
      final refreshStarted = Completer<void>();
      final refreshResponse = Completer<ResponseBody>();
      final adapter = _Adapter((request) async {
        if (request.uri.path == '/auth/refresh') {
          if (!refreshStarted.isCompleted) refreshStarted.complete();
          return refreshResponse.future;
        }
        return request.headers['Authorization'] == 'Bearer example-access'
            ? jsonResponse(401, {})
            : jsonResponse(200, {'ok': true});
      });
      network.setAdapter(adapter);
      final first = network.apiRequest(endpoint: 'auth/me');
      final second = network.apiRequest(endpoint: 'auth/me');
      await refreshStarted.future;
      refreshResponse.complete(
        jsonResponse(200, {
          'accessToken': 'new-access',
          'refreshToken': 'new-refresh',
          'expiresIn': 600,
        }),
      );
      expect((await first).isRight(), isTrue);
      expect((await second).isRight(), isTrue);
      expect(
        adapter.requests.where(
          (request) => request.uri.path == '/auth/refresh',
        ),
        hasLength(1),
      );
      expect(session.tokens?.refreshToken, 'new-refresh');
    },
  );

  test('refused refresh clears session', () async {
    network.setAdapter(_Adapter((_) async => jsonResponse(401, {})));
    expect((await sessionHandler.refreshSession()).isLeft(), isTrue);
    expect(session.isSignedIn, isFalse);
    expect(session.tokens, isNull);
  });

  for (final code in ['invalidCredentials', 'server', 'offline', 'other']) {
    test(
      'a 401 on refresh ends the session when the body says $code',
      () async {
        network.setAdapter(
          _Adapter((_) async => jsonResponse(401, {'code': code})),
        );
        expect((await sessionHandler.refreshSession()).isLeft(), isTrue);
        expect(session.isSignedIn, isFalse);
        expect(session.tokens, isNull);
      },
    );
  }

  Future<void> saveShortSession() => session.save(
    SessionTokens(
      accessToken: 'example-access',
      refreshToken: 'example-refresh',
      expiresAt: DateTime.now().toUtc().add(const Duration(milliseconds: 50)),
    ),
    session.generation,
  );

  test('expiry refreshes the session without signing the user out', () async {
    final adapter = _Adapter(
      (_) async => jsonResponse(200, {
        'accessToken': 'new-access',
        'refreshToken': 'new-refresh',
        'expiresIn': 600,
      }),
    );
    network.setAdapter(adapter);
    var signedOut = false;
    session.addListener(() => signedOut |= !session.isSignedIn);
    await saveShortSession();
    await Future<void>.delayed(const Duration(milliseconds: 250));
    expect(adapter.requests.single.uri.path, '/auth/refresh');
    expect(session.tokens?.accessToken, 'new-access');
    expect(session.hasUsableAccessToken, isTrue);
    expect(signedOut, isFalse);
  });

  test('a refresh refused at expiry signs the user out', () async {
    network.setAdapter(_Adapter((_) async => jsonResponse(401, {})));
    await saveShortSession();
    await Future<void>.delayed(const Duration(milliseconds: 250));
    expect(session.isSignedIn, isFalse);
    expect(session.tokens, isNull);
  });

  test(
    'offline at expiry keeps the session and never sends the old token',
    () async {
      final adapter = _Adapter(
        (options) async => throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        ),
      );
      network.setAdapter(adapter);
      await saveShortSession();
      await Future<void>.delayed(const Duration(milliseconds: 250));
      expect(session.isSignedIn, isTrue);
      final result = await network.apiRequest(endpoint: 'auth/me');
      expect(
        result.fold((failure) => failure.code, (_) => null),
        FailureCode.offline,
      );
      expect(
        adapter.requests.map((request) => request.uri.path),
        everyElement('/auth/refresh'),
      );
    },
  );

  test('network failure during refresh keeps session tokens', () async {
    network.setAdapter(
      _Adapter(
        (options) async => throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        ),
      ),
    );
    expect((await sessionHandler.refreshSession()).isLeft(), isTrue);
    expect(session.tokens?.refreshToken, 'example-refresh');
  });

  test(
    'unsafe request is never automatically repeated after refresh',
    () async {
      final adapter = _Adapter(
        (options) async => options.uri.path == '/auth/refresh'
            ? jsonResponse(200, {
                'accessToken': 'new-access',
                'refreshToken': 'new-refresh',
                'expiresIn': 600,
              })
            : jsonResponse(401, {}),
      );
      network.setAdapter(adapter);
      expect(
        (await network.apiRequest(
          endpoint: 'records',
          method: RequestMethod.post,
        )).isLeft(),
        isTrue,
      );
      expect(
        adapter.requests.where((options) => options.uri.path == '/records'),
        hasLength(1),
      );
    },
  );

  test('API responses use the JsonMap envelope without disk caching', () async {
    network.setAdapter(
      _Adapter(
        (_) async => ResponseBody.fromString(
          jsonEncode([
            {'id': 1},
          ]),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        ),
      ),
    );
    final result = await network.apiRequest(endpoint: 'items');
    expect(result.getOrElse((_) => {}), {
      'data': [
        {'id': 1},
      ],
    });
    expect(Hive.box<dynamic>('api_cache').isEmpty, isTrue);
  });

  test(
    'public images use the same allowed client without authorization',
    () async {
      final adapter = _Adapter(
        (_) async => ResponseBody.fromBytes(
          [1, 2, 3],
          200,
          headers: {
            Headers.contentTypeHeader: ['image/png'],
            'cache-control': ['public, max-age=60'],
          },
        ),
      );
      network.setAdapter(adapter);
      final result = await network.loadPublicImage(
        'https://api.example.com/image.png',
      );
      expect(result.isRight(), isTrue);
      expect(result.fold((_) => null, (image) => image.bytes.toList()), [
        1,
        2,
        3,
      ]);
      expect(
        adapter.requests.single.headers.containsKey('Authorization'),
        isFalse,
      );
      expect(adapter.requests.single.followRedirects, isFalse);
      expect(
        (await network.loadPublicImage(
          'https://elsewhere.example/image.png',
        )).isLeft(),
        isTrue,
      );
      expect(adapter.requests, hasLength(1));
    },
  );

  test(
    'private or no-store responses cannot enter the public image cache',
    () async {
      network.setAdapter(
        _Adapter(
          (_) async => ResponseBody.fromBytes(
            [1, 2, 3],
            200,
            headers: {
              Headers.contentTypeHeader: ['image/png'],
              'cache-control': ['private, no-store'],
            },
          ),
        ),
      );
      final result = await network.loadPublicImage(
        'https://api.example.com/private.png',
      );
      expect(
        result.fold((failure) => failure.code, (_) => null),
        FailureCode.requestBlocked,
      );
    },
  );

  test('deadline cancels the package-owned request token', () async {
    final deadline = ApiRequestDeadline();
    final token = CancelToken();
    final pending = Completer<void>();
    final result = deadline.run<void>(const Duration(milliseconds: 10), () {
      ApiRequestDeadline.current!.attach(token);
      return pending.future;
    });
    await expectLater(result, throwsA(isA<TimeoutException>()));
    expect(token.isCancelled, isTrue);
    pending.complete();
  });
  test(
    'supports multipart writes without accepting caller-supplied credentials',
    () async {
      final adapter = _Adapter((_) async => jsonResponse(200, {'ok': true}));
      network.setAdapter(adapter);
      final result = await network.apiRequest(
        endpoint: 'upload',
        method: RequestMethod.post,
        data: FormData.fromMap({
          'file': MultipartFile.fromBytes([1, 2, 3], filename: 'example.bin'),
        }),
        headers: {'X-Request-Id': 'example'},
      );
      expect(result.isRight(), isTrue);
      expect(
        adapter.requests.single.contentType,
        startsWith('multipart/form-data'),
      );
      expect(
        adapter.requests.single.headers['Authorization'],
        'Bearer example-access',
      );
      expect(adapter.requests.single.headers['X-Request-Id'], 'example');
      final blocked = await network.apiRequest(
        endpoint: 'auth/me',
        headers: {'authorization': 'other'},
      );
      expect(
        blocked.fold((failure) => failure.code, (_) => null),
        FailureCode.requestBlocked,
      );
      expect(adapter.requests, hasLength(1));
    },
  );

  test(
    'token interceptor refuses a protected request after sign-out',
    () async {
      await session.clear();
      final adapter = _Adapter((_) async => jsonResponse(200, {'ok': true}));
      network.setAdapter(adapter);
      final result = await network.apiRequest(endpoint: 'auth/me');
      expect(
        result.fold((failure) => failure.code, (_) => null),
        FailureCode.unauthorized,
      );
      expect(adapter.requests, isEmpty);
      final public = await network.apiRequest(
        endpoint: 'auth/login',
        method: RequestMethod.post,
        requiresAuth: false,
      );
      expect(public.isRight(), isTrue);
      expect(
        adapter.requests.single.headers.containsKey('Authorization'),
        isFalse,
      );
    },
  );

  test('a reply from a prior session is refused', () async {
    final started = Completer<void>();
    final response = Completer<ResponseBody>();
    network.setAdapter(
      _Adapter((_) {
        started.complete();
        return response.future;
      }),
    );
    final result = network.apiRequest(endpoint: 'auth/me');
    await started.future;
    await session.clear();
    response.complete(jsonResponse(200, {'profile': 'old'}));
    expect(
      (await result).fold((failure) => failure.code, (_) => null),
      FailureCode.unauthorized,
    );
  });

  test(
    '401 after one refreshed GET ends the refused session without a second refresh',
    () async {
      final adapter = _Adapter(
        (options) async => options.uri.path == '/auth/refresh'
            ? jsonResponse(200, {
                'accessToken': 'new-access',
                'refreshToken': 'new-refresh',
                'expiresIn': 600,
              })
            : jsonResponse(401, {}),
      );
      network.setAdapter(adapter);
      final result = await network.apiRequest(endpoint: 'auth/me');
      expect(result.isLeft(), isTrue);
      expect(session.isSignedIn, isFalse);
      expect(
        adapter.requests.where(
          (request) => request.uri.path == '/auth/refresh',
        ),
        hasLength(1),
      );
      expect(
        adapter.requests.where((request) => request.uri.path == '/auth/me'),
        hasLength(2),
      );
    },
  );
}
