import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';

import '../../../../core/error/app_failure.dart';
import '../../domain/usecases/get_catalog_start.dart';
import 'product_event.dart';
import 'product_state.dart';

class ProductBloc extends Bloc<ProductEvent, ProductState> {
  ProductBloc({required GetCatalogStart getCatalogStart})
    : _getCatalogStart = getCatalogStart,
      super(const ProductState()) {
    on<ProductsStarted>(_onStarted, transformer: droppable());
  }

  final GetCatalogStart _getCatalogStart;

  Future<void> _onStarted(
    ProductsStarted event,
    Emitter<ProductState> emit,
  ) async {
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
          status: products.isEmpty
              ? ProductStatus.empty
              : ProductStatus.success,
          products: products,
          categories: result.categories,
        ),
      );
    } catch (error) {
      if (emit.isDone) return;

      emit(
        state.copyWith(
          status: ProductStatus.failure,
          failure: error is AppFailure ? error : const UnknownFailure(),
        ),
      );
    }
  }
}
