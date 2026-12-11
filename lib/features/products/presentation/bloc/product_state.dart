import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/error/app_failure.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/product.dart';

part 'product_state.freezed.dart';

enum ProductStatus { initial, loading, filtering, success, empty, failure }

@Freezed(toStringOverride: false)
abstract class ProductState with _$ProductState {
  const factory ProductState({
    @Default(ProductStatus.initial) ProductStatus status,
    @Default(<Product>[]) List<Product> products,
    @Default(<Category>[]) List<Category> categories,
    @Default(false) bool hasLoadedCatalog,
    @Default('') String query,
    String? selectedCategory,
    AppFailure? failure,
  }) = _ProductState;
}
