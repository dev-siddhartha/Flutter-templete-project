import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_template/core/images/public_image_repository.dart';
import 'package:flutter_template/core/widgets/app_network_image.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:slds_flutter/slds_flutter.dart';

class _CacheManager extends Mock implements BaseCacheManager {}

class _ImageRepository implements PublicImageRepository {
  _ImageRepository(this.cacheManager, {this.allowed = true});
  @override
  final BaseCacheManager cacheManager;
  final bool allowed;
  @override
  bool allowsUrl(String url) => allowed;
}

void main() {
  const url = 'https://example.com/avatar.png';

  Widget wrap(PublicImageRepository repository) =>
      RepositoryProvider<PublicImageRepository>.value(
        value: repository,
        child: ScreenUtilInit(
          builder: (context, _) => MaterialApp(
            home: SldsTheme(
              data: SldsTokenSet.light(),
              child: const Scaffold(
                body: AppNetworkImage(imageUrl: url, width: 40, height: 40),
              ),
            ),
          ),
        ),
      );

  testWidgets('uses the configured image cache with loading and error states', (
    tester,
  ) async {
    final cache = _CacheManager();
    final stream = StreamController<FileResponse>();
    when(
      () => cache.getFileStream(
        url,
        key: any(named: 'key'),
        headers: any(named: 'headers'),
        withProgress: true,
      ),
    ).thenAnswer((_) => stream.stream);
    await tester.pumpWidget(wrap(_ImageRepository(cache)));
    await tester.pump();
    expect(find.byType(CachedNetworkImage), findsOneWidget);
    final image = tester.widget<CachedNetworkImage>(
      find.byType(CachedNetworkImage),
    );
    expect(image.cacheManager, same(cache));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    stream.addError(StateError('offline'));
    await stream.close();
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
  });

  testWidgets('blocks unapproved image URL before cache lookup', (
    tester,
  ) async {
    final cache = _CacheManager();
    await tester.pumpWidget(wrap(_ImageRepository(cache, allowed: false)));
    expect(find.byType(CachedNetworkImage), findsNothing);
    expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
    verifyZeroInteractions(cache);
  });
}
