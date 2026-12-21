import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/features/products/data/datasources/product_local_data_source.dart';
import 'package:shoplite/features/products/data/datasources/product_remote_data_source.dart';
import 'package:shoplite/features/products/data/models/product_page_dto.dart';
import 'package:shoplite/features/products/data/repositories/product_cache_policy.dart';
import 'package:shoplite/features/products/data/repositories/product_repository_impl.dart';
import 'package:shoplite/features/products/domain/entities/product_page.dart';

import '../../../../support/shop20_catalog_fixture.dart';

class _Remote extends Mock implements ProductRemoteDataSource {}

class _Cache extends Mock implements ProductLocalDataSource {}

void main() {
  final now = DateTime.utc(2026, 12, 20, 12);
  late _Remote remote;
  late _Cache cache;
  late ProductRepositoryImpl repository;

  setUpAll(() => registerFallbackValue(now));
  setUp(() {
    remote = _Remote();
    cache = _Cache();
    repository = ProductRepositoryImpl(
      remoteDataSource: remote,
      cachePolicy: ProductCachePolicy(cache, now: () => now),
    );
    when(
      () => cache.read<ProductPage>(any(), ProductPageDto.decodeResponse),
    ).thenAnswer((_) async => null);
    when(() => cache.write(any(), any(), any())).thenAnswer((_) async {});
  });

  test(
    'returns mapped products and caches the remote response on success',
    () async {
      // Arrange.
      final json = shop20PageJson();
      final page = ProductPageDto.decodeResponse(json);
      when(
        () => remote.getProducts(limit: 20, skip: 0),
      ).thenAnswer((_) async => (json: json, data: page));

      // Act.
      final result = await repository.getProducts();

      // Assert.
      expect(result, same(page));
      expect(result.items.single.title, 'Desk lamp');
      expect(result.items.single.price, 250000);
      expect(result.total, 1);
      expect(result.skip, 0);
      expect(result.limit, 20);
      expect(result.isStale, isFalse);
      verify(() => remote.getProducts(limit: 20, skip: 0)).called(1);
      verify(() => cache.write(any(), now, json)).called(1);
    },
  );

  test('returns stored products marked stale when the network fails', () async {
    // Arrange.
    final page = ProductPageDto.decodeResponse(shop20PageJson());
    when(
      () => cache.read<ProductPage>(any(), ProductPageDto.decodeResponse),
    ).thenAnswer(
      (_) async => (
        cachedAt: now.subtract(
          ProductCachePolicy.ttl + const Duration(seconds: 1),
        ),
        data: page,
      ),
    );
    when(
      () => remote.getProducts(limit: 20, skip: 0),
    ).thenThrow(const NetworkFailure());

    // Act.
    final result = await repository.getProducts();

    // Assert.
    expect(result.isStale, isTrue);
    expect(result.items, page.items);
    expect(result.total, page.total);
    expect(result.skip, page.skip);
    expect(result.limit, page.limit);
    verify(() => remote.getProducts(limit: 20, skip: 0)).called(1);
    verify(
      () => cache.read<ProductPage>(any(), ProductPageDto.decodeResponse),
    ).called(2);
    verifyNever(() => cache.write(any(), any(), any()));
  });

  test('propagates NetworkFailure when no stored cache exists', () async {
    // Arrange.
    const failure = NetworkFailure();
    when(() => remote.getProducts(limit: 20, skip: 0)).thenThrow(failure);

    // Act and assert.
    await expectLater(repository.getProducts(), throwsA(same(failure)));
    verify(() => remote.getProducts(limit: 20, skip: 0)).called(1);
    verifyNever(() => cache.write(any(), any(), any()));
  });
}
