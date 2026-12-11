import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/features/products/domain/entities/category.dart';
import 'package:shoplite/features/products/domain/entities/product.dart';
import 'package:shoplite/features/products/domain/entities/product_page.dart';
import 'package:shoplite/features/products/domain/repositories/product_repository.dart';
import 'package:shoplite/features/products/presentation/bloc/product_bloc.dart';
import 'package:shoplite/features/products/presentation/bloc/product_event.dart';
import 'package:shoplite/features/products/presentation/bloc/product_state.dart';

const _categories = [Category(slug: 'sports', displayName: 'Sports')];

final class _RecordingRepository implements ProductRepository {
  _RecordingRepository(this.loadProducts);

  final Future<ProductPage> Function(int call) loadProducts;
  final requests = <({int limit, int skip, String? query, String? category})>[];
  int get productCalls => requests.length;

  int categoryCalls = 0;

  @override
  Future<ProductPage> getProducts({
    int limit = 20,
    int skip = 0,
    String? query,
    String? category,
  }) {
    requests.add((limit: limit, skip: skip, query: query, category: category));
    return loadProducts(productCalls);
  }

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
    final bloc = ProductBloc(repository: repository);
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
            hasLoadedCatalog: true,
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
          hasLoadedCatalog: true,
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
            hasLoadedCatalog: true,
          ),
        ]),
      );

      final failed = bloc.stream.firstWhere(
        (state) => state.status == ProductStatus.failure,
      );
      bloc.add(const ProductsStarted());
      await failed;

      bloc
        ..add(const ProductsRetried())
        ..add(const ProductsRetried())
        ..add(const ProductsRetried());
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

  Future<void> startCatalog(ProductBloc bloc) async {
    final loaded = bloc.stream.firstWhere((state) => state.hasLoadedCatalog);
    bloc.add(const ProductsStarted());
    await loaded;
  }

  Future<ProductState> dispatchAndWaitFor(
    ProductBloc bloc,
    ProductEvent event,
    ProductStatus status,
  ) {
    final result = bloc.stream.firstWhere((state) => state.status == status);
    bloc.add(event);
    return result;
  }

  test('debounces three quick edits into one search and one success', () async {
    final stopwatch = Stopwatch();
    final searchTimes = <Duration>[];
    final repository = _RecordingRepository((call) async {
      if (call > 1) searchTimes.add(stopwatch.elapsed);
      return _page([product]);
    });
    final bloc = createBloc(repository);
    await startCatalog(bloc);

    final states = <ProductState>[];
    final subscription = bloc.stream.listen(states.add);
    addTearDown(subscription.cancel);

    final filtering = await dispatchAndWaitFor(
      bloc,
      const SearchQueryChanged('p'),
      ProductStatus.filtering,
    );
    expect(filtering.products, [product]);

    final completed = bloc.stream.firstWhere(
      (state) => state.status == ProductStatus.success,
    );
    bloc.add(const SearchQueryChanged('ph'));
    stopwatch.start();
    bloc.add(const SearchQueryChanged('  phone  '));

    expect((await completed).query, 'phone');
    expect(searchTimes, hasLength(1));
    expect(
      searchTimes.single,
      greaterThanOrEqualTo(const Duration(milliseconds: 400)),
    );
    expect(repository.requests.last, (
      limit: 20,
      skip: 0,
      query: 'phone',
      category: null,
    ));
    expect(
      states.where((state) => state.status == ProductStatus.success),
      hasLength(1),
    );
    expect(repository.categoryCalls, 1);
  });

  test('a newer search hides a superseded in-flight search result', () async {
    final phoneStarted = Completer<void>();
    final phone = Completer<ProductPage>();
    final repository = _RecordingRepository((call) {
      if (call == 2) {
        phoneStarted.complete();
        return phone.future;
      }
      return Future.value(_page([product]));
    });
    final bloc = createBloc(repository);
    await startCatalog(bloc);

    bloc.add(const SearchQueryChanged('phone'));
    await phoneStarted.future;
    expect(repository.requests.last.query, 'phone');

    final filtering = bloc.stream.firstWhere(
      (state) => state.query == 'laptop',
    );
    final completed = bloc.stream.firstWhere(
      (state) => state.status == ProductStatus.success,
    );
    bloc.add(const SearchQueryChanged('laptop'));
    await filtering;
    phone.complete(_page([]));
    await Future<void>.delayed(Duration.zero);

    expect(bloc.state.status, ProductStatus.filtering);
    expect(bloc.state.products, [product]);
    expect((await completed).query, 'laptop');
    expect(repository.requests.last.query, 'laptop');
  });

  test('a category selection supersedes an in-flight search', () async {
    final searchStarted = Completer<void>();
    final search = Completer<ProductPage>();
    final repository = _RecordingRepository((call) {
      if (call == 2) {
        searchStarted.complete();
        return search.future;
      }
      return Future.value(_page([product]));
    });
    final bloc = createBloc(repository);
    await startCatalog(bloc);

    bloc.add(const SearchQueryChanged('ball'));
    await searchStarted.future;
    expect(repository.requests.last.category, isNull);

    final latest = await dispatchAndWaitFor(
      bloc,
      const CategorySelected('sports'),
      ProductStatus.success,
    );
    expect(repository.requests.last, (
      limit: 20,
      skip: 0,
      query: 'ball',
      category: 'sports',
    ));

    search.completeError(const NetworkFailure());
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state, same(latest));
  });

  test(
    'retry keeps both filters and a blank query keeps its category',
    () async {
      const failure = NetworkFailure();
      final repository = _RecordingRepository((call) async {
        if (call == 3) throw failure;
        return _page([product]);
      });
      final bloc = createBloc(repository);
      await startCatalog(bloc);
      await dispatchAndWaitFor(
        bloc,
        const CategorySelected('sports'),
        ProductStatus.success,
      );

      final failed = await dispatchAndWaitFor(
        bloc,
        const SearchQueryChanged('ball'),
        ProductStatus.failure,
      );
      expect(failed.failure, same(failure));
      expect(failed.categories, _categories);
      final failedRequest = repository.requests.last;

      final retried = await dispatchAndWaitFor(
        bloc,
        const ProductsRetried(),
        ProductStatus.success,
      );
      expect(repository.requests.last, failedRequest);
      expect(repository.categoryCalls, 1);
      expect(retried.failure, isNull);

      final blank = await dispatchAndWaitFor(
        bloc,
        const SearchQueryChanged('  '),
        ProductStatus.success,
      );
      expect(repository.requests.last, (
        limit: 20,
        skip: 0,
        query: null,
        category: 'sports',
      ));
      expect(blank.query, isEmpty);
      expect(blank.selectedCategory, 'sports');
    },
  );

  test('clear filters cancels a pending debounce and reloads once', () async {
    final repository = _RecordingRepository(
      (call) async => _page(call == 2 ? [] : [product]),
    );
    final bloc = createBloc(repository);
    await startCatalog(bloc);
    await dispatchAndWaitFor(
      bloc,
      const CategorySelected('sports'),
      ProductStatus.empty,
    );

    final searching = await dispatchAndWaitFor(
      bloc,
      const SearchQueryChanged('ball'),
      ProductStatus.filtering,
    );
    expect(searching.query, 'ball');
    final cleared = await dispatchAndWaitFor(
      bloc,
      const ProductFiltersCleared(),
      ProductStatus.success,
    );
    expect(repository.requests.last, (
      limit: 20,
      skip: 0,
      query: null,
      category: null,
    ));
    expect(repository.productCalls, 3);
    expect(cleared.query, isEmpty);
    expect(cleared.selectedCategory, isNull);

    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(repository.productCalls, 3);
    expect(repository.categoryCalls, 1);
  });
}
