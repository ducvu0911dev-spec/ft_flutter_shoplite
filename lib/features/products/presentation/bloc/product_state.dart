import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/error/app_failure.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/product.dart';

part 'product_state.freezed.dart';

enum ProductStatus { initial, loading, filtering, success, empty, failure }

enum LoadMoreStatus { idle, loading, failure }

@Freezed(toStringOverride: false)
abstract class ProductState with _$ProductState {
  const ProductState._();

  const factory ProductState({
    @Default(ProductStatus.initial) ProductStatus status,
    @Default(<Product>[]) List<Product> products,
    @Default(<Category>[]) List<Category> categories,
    @Default(false) bool hasLoadedCatalog,
    @Default(false) bool isStale,
    @Default('') String query,
    String? selectedCategory,
    AppFailure? failure,
    @Default(false) bool hasMore,
    @Default(0) int nextSkip,
    @Default(LoadMoreStatus.idle) LoadMoreStatus loadMoreStatus,
    AppFailure? loadMoreFailure,
    @Default(false) bool isRefreshing,
    AppFailure? refreshFailure,
  }) = _ProductState;

  bool get canRefresh =>
      status == ProductStatus.success || status == ProductStatus.empty;

  bool get canLoadMore =>
      canRefresh &&
      hasMore &&
      !isRefreshing &&
      loadMoreStatus != LoadMoreStatus.loading &&
      loadMoreFailure?.isRecoverable != false;
}
