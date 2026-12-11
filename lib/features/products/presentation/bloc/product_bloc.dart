import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';

import '../../../../core/error/app_failure.dart';
import '../../domain/entities/product.dart';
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
    on<ProductRefreshEvent>(_onRefresh, transformer: restartable());
  }

  final ProductRepository _repository;
  final GetCatalogStart _getCatalogStart;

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

      final products = result.page.items;
      emit(
        state.copyWith(
          status: _resultStatus(products),
          products: products,
          categories: result.categories,
          hasLoadedCatalog: true,
        ),
      );
    } catch (error) {
      if (emit.isDone) return;

      _emitFailure(error, emit);
    }
  }

  Future<void> _onRefresh(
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

    emit(
      state.copyWith(
        status: ProductStatus.filtering,
        query: query,
        selectedCategory: category,
        failure: null,
      ),
    );

    if (event is SearchQueryChanged) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (emit.isDone) return;
    }

    try {
      final page = await _repository.getProducts(
        limit: 20,
        skip: 0,
        query: query.isEmpty ? null : query,
        category: category,
      );
      if (emit.isDone) return;

      emit(
        state.copyWith(status: _resultStatus(page.items), products: page.items),
      );
    } catch (error) {
      if (emit.isDone) return;
      _emitFailure(error, emit);
    }
  }

  ProductStatus _resultStatus(List<Product> products) =>
      products.isEmpty ? ProductStatus.empty : ProductStatus.success;

  void _emitFailure(Object error, Emitter<ProductState> emit) {
    emit(
      state.copyWith(
        status: ProductStatus.failure,
        failure: error is AppFailure ? error : const UnknownFailure(),
      ),
    );
  }
}
