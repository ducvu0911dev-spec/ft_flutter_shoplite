import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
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
  final forceRefreshFlags = <bool>[];
  int get productCalls => requests.length;

  int categoryCalls = 0;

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
    requests.add((limit: limit, skip: skip, query: query, category: category));
    forceRefreshFlags.add(forceRefresh);
    return loadProducts(productCalls);
  }

  @override
  Future<List<Category>> getCategories() async {
    categoryCalls++;
    return _categories;
  }
}

ProductPage _page(
  List<Product> items, {
  int? total,
  int skip = 0,
  int limit = 20,
  bool isStale = false,
}) => ProductPage(
  items: items,
  total: total ?? items.length,
  skip: skip,
  limit: limit,
  isStale: isStale,
);

void main() {
  Product productWithId(int id) => Product(
    id: id,
    title: 'Football',
    description: 'Size 5',
    category: 'sports',
    price: 250000,
    rating: 4.5,
    stock: 3,
    thumbnail: 'https://example.com/football.jpg',
    imageUrls: const [],
  );
  final product = productWithId(1);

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
            nextSkip: 20,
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
          nextSkip: 20,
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

  test('reports an unexpected error once and exits catalog loading', () async {
    final originalDebugPrint = debugPrint;
    addTearDown(() => debugPrint = originalDebugPrint);
    final reports = <String>[];
    debugPrint = (message, {wrapWidth}) => reports.add(message!);
    final bloc = createBloc(
      _RecordingRepository((_) async => throw StateError('private detail')),
    );
    final states = bloc.stream.take(2).toList();

    bloc.add(const ProductsStarted());

    final [loading, failed] = await states;
    expect(loading.status, ProductStatus.loading);
    expect(failed.status, ProductStatus.failure);
    expect(failed.failure, const UnknownFailure());
    expect(reports.single, contains('ShopLite error: StateError\n#0'));
    expect(reports.single, isNot(contains('private detail')));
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
            nextSkip: 20,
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

  test(
    'drops a scroll burst, appends unique ids, and stops at the end',
    () async {
      final nextPage = Completer<ProductPage>();
      final repository = _RecordingRepository((call) {
        if (call == 1) {
          return Future.value(_page([product, product], total: 11, limit: 7));
        }
        return nextPage.future;
      });
      final bloc = createBloc(repository);
      await startCatalog(bloc);
      final original = bloc.state.products;
      expect(original, [product]);

      final loaded = bloc.stream.firstWhere((state) => !state.hasMore);
      bloc
        ..add(const ProductsNextPageRequested())
        ..add(const ProductsNextPageRequested())
        ..add(const ProductsNextPageRequested());
      await Future<void>.delayed(Duration.zero);

      expect(repository.requests.map((request) => request.skip), [0, 7]);
      expect(repository.requests.last.limit, 20);
      expect(bloc.state.loadMoreStatus, LoadMoreStatus.loading);
      expect(bloc.state.products, original);

      final second = productWithId(2);
      final third = productWithId(3);
      nextPage.complete(
        _page([product, second, second, third], total: 11, skip: 7, limit: 4),
      );
      final result = await loaded;
      expect(result.products, [product, second, third]);
      expect(original, [product]);
      expect(result.nextSkip, 11);
      expect(result.loadMoreStatus, LoadMoreStatus.idle);

      bloc.add(const ProductsNextPageRequested());
      await Future<void>.delayed(Duration.zero);
      expect(repository.productCalls, 2);
    },
  );

  test('page failure keeps items and retry uses the same offset', () async {
    const failure = NetworkFailure();
    final second = productWithId(2);
    final repository = _RecordingRepository(
      (call) async => switch (call) {
        1 => _page([product], total: 21),
        2 => throw failure,
        _ => _page([second], total: 21, skip: 20),
      },
    );
    final bloc = createBloc(repository);
    await startCatalog(bloc);

    final failed = bloc.stream.firstWhere(
      (state) => state.loadMoreStatus == LoadMoreStatus.failure,
    );
    bloc.add(const ProductsNextPageRequested());
    final state = await failed;
    expect(state.products, [product]);
    expect(state.status, ProductStatus.success);
    expect(state.failure, isNull);
    expect(state.loadMoreFailure, same(failure));
    expect(state.nextSkip, 20);

    final retried = bloc.stream.firstWhere((state) => !state.hasMore);
    bloc.add(const ProductsNextPageRequested());
    expect((await retried).products, [product, second]);
    expect(bloc.state.loadMoreFailure, isNull);
    expect(repository.requests.map((request) => request.skip), [0, 20, 20]);
  });

  test('combined filters can page through empty search results', () async {
    final repository = _RecordingRepository(
      (call) async => switch (call) {
        1 || 2 => _page([product]),
        3 => _page([], total: 41),
        4 => _page([product], total: 41, skip: 20),
        _ => _page([], total: 41, skip: 40),
      },
    );
    final bloc = createBloc(repository);
    await startCatalog(bloc);
    await dispatchAndWaitFor(
      bloc,
      const CategorySelected('sports'),
      ProductStatus.success,
    );
    final empty = await dispatchAndWaitFor(
      bloc,
      const SearchQueryChanged('ball'),
      ProductStatus.empty,
    );
    expect(empty.canLoadMore, isTrue);

    final found = await dispatchAndWaitFor(
      bloc,
      const ProductsNextPageRequested(),
      ProductStatus.success,
    );
    expect(found.products, [product]);
    expect(found.nextSkip, 40);

    final ended = bloc.stream.firstWhere((state) => !state.hasMore);
    bloc.add(const ProductsNextPageRequested());
    expect((await ended).products, [product]);
    expect(repository.requests.skip(2), [
      (limit: 20, skip: 0, query: 'ball', category: 'sports'),
      (limit: 20, skip: 20, query: 'ball', category: 'sports'),
      (limit: 20, skip: 40, query: 'ball', category: 'sports'),
    ]);
  });

  test(
    'filter changes let a new page load before the old request ends',
    () async {
      final outdated = Completer<ProductPage>();
      final firstFiltered = productWithId(2);
      final secondFiltered = productWithId(3);
      final repository = _RecordingRepository(
        (call) => switch (call) {
          1 => Future.value(_page([product], total: 21)),
          2 => outdated.future,
          3 => Future.value(_page([firstFiltered], total: 21)),
          _ => Future.value(_page([secondFiltered], total: 21, skip: 20)),
        },
      );
      final bloc = createBloc(repository);
      await startCatalog(bloc);
      final loading = bloc.stream.firstWhere(
        (state) => state.loadMoreStatus == LoadMoreStatus.loading,
      );
      bloc.add(const ProductsNextPageRequested());
      await loading;

      await dispatchAndWaitFor(
        bloc,
        const CategorySelected('sports'),
        ProductStatus.success,
      );
      final ended = bloc.stream.firstWhere((state) => !state.hasMore);
      bloc.add(const ProductsNextPageRequested());
      final filtered = await ended;
      expect(filtered.products, [firstFiltered, secondFiltered]);
      expect(repository.requests.last.category, 'sports');

      outdated.complete(_page([product], total: 21, skip: 20));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state, same(filtered));
    },
  );

  test(
    'refresh retains items and replaces the first page on success',
    () async {
      final outdated = Completer<ProductPage>();
      final refresh = Completer<ProductPage>();
      final repository = _RecordingRepository(
        (call) => switch (call) {
          1 || 2 => Future.value(_page([product])),
          3 => Future.value(_page([product], total: 21)),
          4 => outdated.future,
          _ => refresh.future,
        },
      );
      final bloc = createBloc(repository);
      await startCatalog(bloc);
      await dispatchAndWaitFor(
        bloc,
        const CategorySelected('sports'),
        ProductStatus.success,
      );
      await dispatchAndWaitFor(
        bloc,
        const SearchQueryChanged('ball'),
        ProductStatus.success,
      );
      final loading = bloc.stream.firstWhere(
        (state) => state.loadMoreStatus == LoadMoreStatus.loading,
      );
      bloc.add(const ProductsNextPageRequested());
      await loading;

      final completion = Completer<void>();
      final refreshing = bloc.stream.firstWhere((state) => state.isRefreshing);
      bloc.add(ProductsRefreshed(completion: completion));
      final retained = await refreshing;
      expect(retained.products, [product]);
      expect(retained.status, ProductStatus.success);
      expect(retained.canLoadMore, isFalse);
      expect(completion.isCompleted, isFalse);
      expect(repository.requests.last, (
        limit: 20,
        skip: 0,
        query: 'ball',
        category: 'sports',
      ));

      final replacement = productWithId(2);
      refresh.complete(_page([replacement, replacement], total: 30, limit: 10));
      await completion.future;
      expect(bloc.state.products, [replacement]);
      expect(bloc.state.nextSkip, 10);
      expect(bloc.state.hasMore, isTrue);
      expect(bloc.state.isRefreshing, isFalse);
      expect(repository.categoryCalls, 1);

      final refreshed = bloc.state;
      outdated.completeError(const NetworkFailure());
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state, same(refreshed));
    },
  );

  test(
    'staleness follows displayed pages and offline refresh preserves pagination',
    () async {
      final cachedProduct = productWithId(2);
      final nextProduct = productWithId(3);
      final replacement = productWithId(4);
      final repository = _RecordingRepository(
        (call) async => switch (call) {
          1 => _page([product], total: 41),
          2 => _page([cachedProduct], total: 41, skip: 20, isStale: true),
          3 => _page([nextProduct], total: 41, skip: 40),
          4 => _page([product], total: 41, isStale: true),
          _ => _page([replacement]),
        },
      );
      final bloc = createBloc(repository);
      await startCatalog(bloc);
      expect(bloc.state.isStale, isFalse);

      final cached = bloc.stream.firstWhere((state) => state.nextSkip == 40);
      bloc.add(const ProductsNextPageRequested());
      expect((await cached).isStale, isTrue);

      final last = bloc.stream.firstWhere((state) => !state.hasMore);
      bloc.add(const ProductsNextPageRequested());
      expect((await last).isStale, isTrue);

      final offline = Completer<void>();
      bloc.add(ProductsRefreshed(completion: offline));
      await offline.future;
      expect(bloc.state.products, [product, cachedProduct, nextProduct]);
      expect(bloc.state.isStale, isTrue);
      expect(bloc.state.nextSkip, 60);
      expect(bloc.state.hasMore, isFalse);
      expect(bloc.state.refreshFailure, isNull);

      final online = Completer<void>();
      bloc.add(ProductsRefreshed(completion: online));
      await online.future;
      expect(bloc.state.products, [replacement]);
      expect(bloc.state.isStale, isFalse);
      expect(repository.requests.map((request) => request.skip), [
        0,
        20,
        40,
        0,
        0,
      ]);
      expect(repository.forceRefreshFlags, [false, false, false, true, true]);
    },
  );

  test(
    'new refresh supersedes the old one and reports failure separately',
    () async {
      final outdated = Completer<ProductPage>();
      final refresh = Completer<ProductPage>();
      final repository = _RecordingRepository(
        (call) => switch (call) {
          1 => Future.value(_page([product], total: 21)),
          2 => outdated.future,
          _ => refresh.future,
        },
      );
      final bloc = createBloc(repository);
      await startCatalog(bloc);

      final oldCompletion = Completer<void>();
      final refreshing = bloc.stream.firstWhere((state) => state.isRefreshing);
      bloc.add(ProductsRefreshed(completion: oldCompletion));
      await refreshing;
      final completion = Completer<void>();
      bloc.add(ProductsRefreshed(completion: completion));
      await oldCompletion.future;
      expect(repository.productCalls, 3);
      expect(completion.isCompleted, isFalse);

      const failure = NetworkFailure();
      refresh.completeError(failure);
      await completion.future;
      final failed = bloc.state;
      expect(failed.products, [product]);
      expect(failed.nextSkip, 20);
      expect(failed.hasMore, isTrue);
      expect(failed.status, ProductStatus.success);
      expect(failed.failure, isNull);
      expect(failed.loadMoreFailure, isNull);
      expect(failed.refreshFailure, same(failure));
      expect(failed.isRefreshing, isFalse);

      outdated.complete(_page([]));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state, same(failed));
    },
  );
}
