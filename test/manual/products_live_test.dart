import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/core/network/dio_client.dart';
import 'package:shoplite/features/products/data/datasources/product_local_data_source.dart';
import 'package:shoplite/features/products/data/datasources/product_remote_data_source.dart';
import 'package:shoplite/features/products/data/repositories/product_cache_policy.dart';
import 'package:shoplite/features/products/data/repositories/product_repository_impl.dart';
import 'package:shoplite/features/products/domain/usecases/get_catalog_start.dart';

import '../support/product_cache_fixture.dart';

// Read-only verification against a migrated backend with demo catalog seed.
// No credentials, account creation, database mutations or storage plugin needed.
void main() {
  const enabled = bool.fromEnvironment('SHOP7_LIVE_CATALOG');
  late ProductCachePolicy policy;
  setUp(() async {
    policy = ProductCachePolicy(
      ProductLocalDataSource(await openTestProductCache()),
    );
  });

  test('live catalog startup returns the first page and categories', () async {
    final client = DioClient(tokenProvider: () => null);
    addTearDown(() => client.dio.close(force: true));
    final repository = ProductRepositoryImpl(
      remoteDataSource: ProductRemoteDataSource(client.dio),
      cachePolicy: policy,
    );
    final result = await GetCatalogStart(repository)(limit: 1);
    expect(result.page.skip, 0);
    expect(result.page.limit, 1);
    expect(result.page.items, hasLength(1));
    expect(result.categories, isNotEmpty);
    debugPrint(
      'catalog startup: pageCount=${result.page.items.length}, '
      'categoryCount=${result.categories.length}, skip=${result.page.skip}',
    );
  }, skip: !enabled);

  test(
    'live seeded catalog supports all repository branches and categories',
    () async {
      final client = DioClient(tokenProvider: () => null);
      addTearDown(() => client.dio.close(force: true));
      final repository = ProductRepositoryImpl(
        remoteDataSource: ProductRemoteDataSource(client.dio),
        cachePolicy: policy,
      );
      final categories = await repository.getCategories();
      expect(categories.any((item) => item.slug == 'home-decoration'), isTrue);
      debugPrint('categories: object mapping OK, count=${categories.length}');

      final first = await repository.getProducts(limit: 1);
      expect(first.items, hasLength(1));
      expect(first.hasMore, isTrue);
      debugPrint(
        'list: count=${first.items.length}, total=${first.total}, skip=${first.skip}, limit=${first.limit}',
      );
      final last = await repository.getProducts(
        limit: 1,
        skip: first.total - 1,
      );
      expect(last.items, hasLength(1));
      expect(last.hasMore, isFalse);
      debugPrint('last page: skip=${last.skip}, hasMore=${last.hasMore}');

      final search = await repository.getProducts(query: ' lamp ', limit: 1);
      expect(search.items, isNotEmpty);
      debugPrint('search: count=${search.items.length}, total=${search.total}');
      final category = await repository.getProducts(
        category: ' home-decoration ',
      );
      expect(category.items, isNotEmpty);
      expect(
        category.items.every((item) => item.category == 'home-decoration'),
        isTrue,
      );
      debugPrint(
        'category: count=${category.items.length}, total=${category.total}',
      );
      final combined = await repository.getProducts(
        query: ' lamp ',
        category: ' home-decoration ',
        limit: 1,
      );
      expect(
        combined.items.map((item) => item.id),
        search.items
            .where((item) => item.category == 'home-decoration')
            .map((item) => item.id),
      );
      expect(combined.total, search.total);
      expect(combined.skip, search.skip);
      expect(combined.limit, search.limit);
      debugPrint(
        'search + category: count=${combined.items.length}, serverTotal=${combined.total}',
      );

      final filtered = await repository.getProducts(
        query: 'lamp',
        category: 'smartphones',
        limit: 1,
      );
      expect(filtered.items, isEmpty);
      expect(filtered.total, search.total);
      debugPrint(
        'local filter: empty retained page, serverTotal=${filtered.total}, hasMore=${filtered.hasMore}',
      );
      await expectLater(
        repository.getProducts(category: 'shop7-unknown-category'),
        throwsA(
          isA<ServerFailure>()
              .having((failure) => failure.statusCode, 'status', 404)
              .having((failure) => failure.code, 'code', 'CATEGORY_NOT_FOUND'),
        ),
      );
      debugPrint('unknown category: ServerFailure(404, CATEGORY_NOT_FOUND)');
    },
    skip: !enabled,
  );

  test('real socket refusal and delayed response map to app failures', () async {
    final client = DioClient(tokenProvider: () => null);
    addTearDown(() => client.dio.close(force: true));
    final repository = ProductRepositoryImpl(
      remoteDataSource: ProductRemoteDataSource(client.dio),
      cachePolicy: policy,
    );
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final port = server.port;
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      try {
        request.response.statusCode = HttpStatus.ok;
        await request.response.close();
      } on SocketException {
        // The test client already timed out and disconnected.
      }
    });
    // Test-only target/timeout override; application defaults remain unchanged.
    client.dio.options.baseUrl = 'http://127.0.0.1:$port/';
    client.dio.options.receiveTimeout = const Duration(milliseconds: 50);
    await expectLater(repository.getProducts(), throwsA(isA<TimeoutFailure>()));
    debugPrint('real delayed HTTP response: TimeoutFailure');
    await server.close(force: true);
    await expectLater(repository.getProducts(), throwsA(isA<NetworkFailure>()));
    debugPrint(
      'real refused socket: NetworkFailure (not a device-offline test)',
    );
  }, skip: !enabled);
}
