import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/features/products/domain/entities/category.dart';
import 'package:shoplite/features/products/domain/entities/product.dart';
import 'package:shoplite/features/products/domain/entities/product_page.dart';
import 'package:shoplite/features/products/domain/repositories/product_repository.dart';
import 'package:shoplite/features/products/domain/usecases/get_catalog_start.dart';
import 'package:shoplite/features/products/presentation/bloc/product_bloc.dart';
import 'package:shoplite/features/products/presentation/bloc/product_event.dart';
import 'package:shoplite/features/products/presentation/bloc/product_state.dart';

const _categories = [Category(slug: 'sports', displayName: 'Sports')];

final class _RecordingRepository implements ProductRepository {
  _RecordingRepository(this.loadProducts);

  final Future<ProductPage> Function(int call) loadProducts;
  int productCalls = 0;
  int categoryCalls = 0;

  @override
  Future<ProductPage> getProducts({
    int limit = 20,
    int skip = 0,
    String? query,
    String? category,
  }) => loadProducts(++productCalls);

  @override
  Future<List<Category>> getCategories() async {
    categoryCalls++;
    return _categories;
  }
}

ProductPage _page(List<Product> items) =>
    ProductPage(items: items, total: items.length, skip: 0, limit: 20);

void main() {
  final product = Product(
    id: 1,
    title: 'Football',
    description: 'Size 5',
    category: 'sports',
    price: 250000,
    rating: 4.5,
    stock: 3,
    thumbnail: 'https://example.com/football.jpg',
    imageUrls: const [],
  );

  ProductBloc createBloc(_RecordingRepository repository) {
    final bloc = ProductBloc(getCatalogStart: GetCatalogStart(repository));
    addTearDown(bloc.close);
    return bloc;
  }

  test(
    'starts idle and emits loading before success with categories',
    () async {
      final repository = _RecordingRepository((_) async => _page([product]));
      final bloc = createBloc(repository);

      expect(bloc.state, const ProductState());
      expect(repository.productCalls, 0);
      expect(repository.categoryCalls, 0);
      final states = expectLater(
        bloc.stream,
        emitsInOrder([
          const ProductState(status: ProductStatus.loading),
          ProductState(
            status: ProductStatus.success,
            products: [product],
            categories: _categories,
          ),
        ]),
      );

      bloc.add(const ProductsStarted());
      await states;

      expect(repository.productCalls, 1);
      expect(repository.categoryCalls, 1);
      expect(bloc.state.products.clear, throwsUnsupportedError);
      expect(bloc.state.categories.clear, throwsUnsupportedError);
    },
  );

  test('emits empty and keeps categories when there are no products', () async {
    final bloc = createBloc(_RecordingRepository((_) async => _page([])));
    final states = expectLater(
      bloc.stream,
      emitsInOrder([
        const ProductState(status: ProductStatus.loading),
        const ProductState(
          status: ProductStatus.empty,
          categories: _categories,
        ),
      ]),
    );

    bloc.add(const ProductsStarted());
    await states;
  });

  for (final failure in [const NetworkFailure(), const ParseFailure()]) {
    test('preserves the original ${failure.runtimeType}', () async {
      final bloc = createBloc(_RecordingRepository((_) async => throw failure));
      final states = expectLater(
        bloc.stream,
        emitsInOrder([
          const ProductState(status: ProductStatus.loading),
          ProductState(status: ProductStatus.failure, failure: failure),
        ]),
      );

      bloc.add(const ProductsStarted());
      await states;

      expect(bloc.state.failure, same(failure));
    });
  }

  test('maps unexpected errors to a safe failure', () async {
    final bloc = createBloc(
      _RecordingRepository((_) async => throw StateError('Unexpected error')),
    );
    final failure = bloc.stream.firstWhere(
      (state) => state.status == ProductStatus.failure,
    );

    bloc.add(const ProductsStarted());

    expect((await failure).failure, isA<UnknownFailure>());
  });

  test(
    'retry clears failure and drops repeated events during the load',
    () async {
      final retry = Completer<ProductPage>();
      const failure = NetworkFailure();
      final repository = _RecordingRepository((call) async {
        if (call == 1) throw failure;
        return retry.future;
      });
      final bloc = createBloc(repository);
      final states = expectLater(
        bloc.stream,
        emitsInOrder([
          const ProductState(status: ProductStatus.loading),
          const ProductState(status: ProductStatus.failure, failure: failure),
          const ProductState(status: ProductStatus.loading),
          ProductState(
            status: ProductStatus.success,
            products: [product],
            categories: _categories,
          ),
        ]),
      );

      final failed = bloc.stream.firstWhere(
        (state) => state.status == ProductStatus.failure,
      );
      bloc.add(const ProductsStarted());
      await failed;

      bloc
        ..add(const ProductsStarted())
        ..add(const ProductsStarted())
        ..add(const ProductsStarted());
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.status, ProductStatus.loading);
      expect(repository.productCalls, 2);
      expect(repository.categoryCalls, 2);

      retry.complete(_page([product]));
      await states;
      await Future<void>.delayed(Duration.zero);
      expect(repository.productCalls, 2);
      expect(repository.categoryCalls, 2);
    },
  );
}
