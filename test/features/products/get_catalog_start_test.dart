import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/features/products/domain/entities/category.dart';
import 'package:shoplite/features/products/domain/entities/product.dart';
import 'package:shoplite/features/products/domain/entities/product_page.dart';
import 'package:shoplite/features/products/domain/repositories/product_repository.dart';
import 'package:shoplite/features/products/domain/usecases/get_catalog_start.dart';

final class _PendingRepository implements ProductRepository {
  final products = Completer<ProductPage>();
  final categories = Completer<List<Category>>();
  final calls = <String>[];
  int? requestedLimit;

  @override
  Future<Product> getProductById(int id) => throw UnimplementedError();

  @override
  Future<ProductPage> getProducts({
    int limit = 20,
    int skip = 0,
    String? query,
    String? category,
    bool forceRefresh = false,
  }) {
    calls.add('products started');
    requestedLimit = limit;
    expect(skip, 0);
    expect(query, isNull);
    expect(category, isNull);
    return products.future;
  }

  @override
  Future<List<Category>> getCategories() {
    calls.add('categories started');
    return categories.future;
  }
}

void main() {
  ProductPage emptyPage() =>
      ProductPage(items: [], total: 0, skip: 0, limit: 20);

  test(
    'starts both requests before either completes and waits for both',
    () async {
      final repository = _PendingRepository();
      var completed = false;
      final pending = GetCatalogStart(repository)().then((result) {
        completed = true;
        return result;
      });
      // No timers or scheduling tolerance: neither request can finish yet.
      expect(repository.calls, ['products started', 'categories started']);
      expect(repository.products.isCompleted, isFalse);
      expect(repository.categories.isCompleted, isFalse);
      expect(repository.requestedLimit, 20);
      final page = emptyPage();
      repository.products.complete(page);
      await Future<void>.delayed(Duration.zero);
      expect(completed, isFalse);
      final categories = [
        const Category(slug: 'sports', displayName: 'Sports'),
      ];
      repository.categories.complete(categories);
      final result = await pending;
      expect(result.page, same(page));
      expect(result.categories.single, same(categories.single));
      categories.clear();
      expect(result.categories, hasLength(1));
      expect(() => result.categories.clear(), throwsUnsupportedError);
    },
  );

  test(
    'supports categories finishing first and a custom first-page limit',
    () async {
      final repository = _PendingRepository();
      final pending = GetCatalogStart(repository)(limit: 7);
      expect(repository.requestedLimit, 7);
      repository.categories.complete([]);
      repository.products.complete(
        ProductPage(items: [], total: 0, skip: 0, limit: 7),
      );
      final result = await pending;
      expect(result.page.limit, 7);
      expect(result.categories, isEmpty);
    },
  );

  for (final failure in <AppFailure>[
    const NetworkFailure(),
    const TimeoutFailure(),
    const ParseFailure(),
    const ServerFailure(503),
  ]) {
    for (final productsFail in [true, false]) {
      test(
        '${failure.runtimeType} from ${productsFail ? 'products' : 'categories'} is preserved',
        () async {
          final repository = _PendingRepository();
          final pending = GetCatalogStart(repository)();
          final assertion = expectLater(pending, throwsA(same(failure)));
          if (productsFail) {
            repository.products.completeError(failure);
          } else {
            repository.categories.completeError(failure);
          }
          // eagerError must propagate without waiting for the other request.
          await assertion;
          if (productsFail) {
            repository.categories.complete([]);
          } else {
            repository.products.complete(emptyPage());
          }
        },
      );
    }
  }

  test(
    'observes a later failure from the other request without leaking it',
    () async {
      final repository = _PendingRepository();
      final pending = GetCatalogStart(repository)();
      const first = NetworkFailure();
      final assertion = expectLater(pending, throwsA(same(first)));
      repository.products.completeError(first);
      await assertion;
      repository.categories.completeError(const TimeoutFailure());
      await Future<void>.delayed(Duration.zero);
      // flutter_test fails this test if a secondary asynchronous error escapes.
    },
  );
}
