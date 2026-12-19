import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';

import '../../../../core/error/app_error_reporter.dart';
import '../../../../core/error/app_failure.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_page.dart';
import '../../domain/repositories/product_repository.dart';
import '../../domain/usecases/get_catalog_start.dart';
import 'product_event.dart';
import 'product_state.dart';

class ProductBloc extends Bloc<ProductEvent, ProductState> {
  ProductBloc({required ProductRepository repository})
    : _repository = repository,
      _getCatalogStart = GetCatalogStart(repository),
      super(const ProductState()) {
    on<ProductsStarted>(_onStarted, transformer: droppable());
    // Search, category, reset, and retry share the same cancellation scope.
    on<ProductRefreshEvent>(_onFilter, transformer: restartable());
    on<ProductsNextPageRequested>(_onNextPage, transformer: droppable());
    on<ProductsRefreshed>(_onRefresh, transformer: restartable());
  }

  final ProductRepository _repository;
  final GetCatalogStart _getCatalogStart;
  Completer<ProductPage?>? _pendingPage;
  Completer<ProductPage?>? _pendingRefresh;

  Future<void> _onStarted(
    ProductsStarted event,
    Emitter<ProductState> emit,
  ) async {
    if (state.hasLoadedCatalog) return;

    emit(
      state.copyWith(
        status: ProductStatus.loading,
        products: const [],
        categories: const [],
        failure: null,
      ),
    );

    try {
      final result = await _getCatalogStart();
      if (emit.isDone) return;

      emit(
        _withFirstPage(
          result.page,
        ).copyWith(categories: result.categories, hasLoadedCatalog: true),
      );
    } catch (error, stackTrace) {
      final failure = reportUnexpectedFailure(error, stackTrace);
      if (emit.isDone) return;

      _emitFailure(failure, emit);
    }
  }

  Future<void> _onFilter(
    ProductRefreshEvent event,
    Emitter<ProductState> emit,
  ) async {
    if (!state.hasLoadedCatalog) {
      if (event is ProductsRetried) add(const ProductsStarted());
      return;
    }

    final (query, category) = switch (event) {
      SearchQueryChanged(:final query) => (
        query.trim(),
        state.selectedCategory,
      ),
      CategorySelected(:final slug) => (state.query, slug),
      ProductFiltersCleared() => ('', null),
      ProductsRetried() => (state.query, state.selectedCategory),
    };

    _invalidatePageRequests();
    emit(
      state.copyWith(
        status: ProductStatus.filtering,
        query: query,
        selectedCategory: category,
        failure: null,
        hasMore: false,
        nextSkip: 0,
        loadMoreStatus: LoadMoreStatus.idle,
        loadMoreFailure: null,
        isRefreshing: false,
        refreshFailure: null,
      ),
    );

    if (event is SearchQueryChanged) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (emit.isDone) return;
    }

    try {
      final page = await _loadPage(query, category);
      if (emit.isDone) return;

      emit(_withFirstPage(page));
    } catch (error, stackTrace) {
      final failure = reportUnexpectedFailure(error, stackTrace);
      if (emit.isDone) return;
      _emitFailure(failure, emit);
    }
  }

  Future<void> _onNextPage(
    ProductsNextPageRequested event,
    Emitter<ProductState> emit,
  ) async {
    if (isClosed || !state.canLoadMore) return;

    final ProductState(:query, :selectedCategory, :nextSkip) = state;
    final request = _pendingPage = Completer<ProductPage?>();
    bool isCurrent() =>
        !emit.isDone &&
        identical(_pendingPage, request) &&
        state.query == query &&
        state.selectedCategory == selectedCategory;

    emit(
      state.copyWith(
        loadMoreStatus: LoadMoreStatus.loading,
        loadMoreFailure: null,
      ),
    );

    try {
      final page = await Future.any<ProductPage?>([
        _loadPage(query, selectedCategory, skip: nextSkip),
        request.future,
      ]);
      if (page == null || !isCurrent()) return;

      final seenIds = {for (final product in state.products) product.id};
      final products = [
        ...state.products,
        ...page.items.where((product) => seenIds.add(product.id)),
      ];
      emit(
        state.copyWith(
          products: products,
          status: _resultStatus(products),
          isStale: state.isStale || page.isStale,
          hasMore: page.hasMore,
          nextSkip: page.nextSkip,
          loadMoreStatus: LoadMoreStatus.idle,
        ),
      );
    } catch (error, stackTrace) {
      final failure = reportUnexpectedFailure(error, stackTrace);
      if (!isCurrent()) return;
      emit(
        state.copyWith(
          loadMoreStatus: LoadMoreStatus.failure,
          loadMoreFailure: failure,
        ),
      );
    } finally {
      if (identical(_pendingPage, request)) _pendingPage = null;
    }
  }

  Future<void> _onRefresh(
    ProductsRefreshed event,
    Emitter<ProductState> emit,
  ) async {
    final completion = event.completion;
    try {
      if (isClosed || !state.canRefresh) return;

      _invalidatePageRequests();
      final request = _pendingRefresh = Completer<ProductPage?>();
      final ProductState(:query, :selectedCategory, :loadMoreStatus) = state;
      emit(
        state.copyWith(
          isRefreshing: true,
          refreshFailure: null,
          loadMoreStatus: loadMoreStatus == LoadMoreStatus.loading
              ? LoadMoreStatus.idle
              : loadMoreStatus,
        ),
      );

      try {
        final page = await Future.any<ProductPage?>([
          _loadPage(query, selectedCategory, forceRefresh: true),
          request.future,
        ]);
        if (page == null ||
            emit.isDone ||
            !identical(_pendingRefresh, request)) {
          return;
        }

        emit(
          page.isStale
              ? state.copyWith(isRefreshing: false, isStale: true)
              : _withFirstPage(page),
        );
      } catch (error, stackTrace) {
        final failure = reportUnexpectedFailure(error, stackTrace);
        if (emit.isDone || !identical(_pendingRefresh, request)) return;
        emit(state.copyWith(isRefreshing: false, refreshFailure: failure));
      } finally {
        if (identical(_pendingRefresh, request)) _pendingRefresh = null;
      }
    } finally {
      if (completion != null && !completion.isCompleted) completion.complete();
    }
  }

  Future<ProductPage> _loadPage(
    String query,
    String? category, {
    int skip = 0,
    bool forceRefresh = false,
  }) => _repository.getProducts(
    limit: ProductPage.defaultLimit,
    skip: skip,
    query: query.isEmpty ? null : query,
    category: category,
    forceRefresh: forceRefresh,
  );

  ProductState _withFirstPage(ProductPage page) {
    final seenIds = <int>{};
    final products = page.items
        .where((product) => seenIds.add(product.id))
        .toList();
    return state.copyWith(
      status: _resultStatus(products),
      products: products,
      isStale: page.isStale,
      hasMore: page.hasMore,
      nextSkip: page.nextSkip,
      loadMoreStatus: LoadMoreStatus.idle,
      loadMoreFailure: null,
      isRefreshing: false,
      refreshFailure: null,
    );
  }

  void _invalidatePageRequests() {
    // Release the page handler immediately even if the HTTP call is still running.
    _pendingPage?.complete(null);
    _pendingPage = null;
    _pendingRefresh?.complete(null);
    _pendingRefresh = null;
  }

  @override
  Future<void> close() {
    _invalidatePageRequests();
    return super.close();
  }

  ProductStatus _resultStatus(List<Product> products) =>
      products.isEmpty ? ProductStatus.empty : ProductStatus.success;

  void _emitFailure(AppFailure failure, Emitter<ProductState> emit) {
    emit(
      state.copyWith(
        status: ProductStatus.failure,
        failure: failure,
        isRefreshing: false,
        isStale: false,
      ),
    );
  }
}
