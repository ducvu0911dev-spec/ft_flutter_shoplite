import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_error_reporter.dart';
import '../../../../core/error/app_failure.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';

sealed class ProductDetailState {
  const ProductDetailState();
}

final class ProductDetailLoading extends ProductDetailState {
  const ProductDetailLoading();
}

final class ProductDetailSuccess extends ProductDetailState {
  const ProductDetailSuccess(this.product);

  final Product product;
}

final class ProductDetailFailure extends ProductDetailState {
  const ProductDetailFailure(this.failure);

  final AppFailure failure;
}

final class ProductDetailCubit extends Cubit<ProductDetailState> {
  ProductDetailCubit({required ProductRepository repository, required int id})
    : _repository = repository,
      _id = id,
      super(const ProductDetailLoading()) {
    unawaited(_load());
  }

  final ProductRepository _repository;
  final int _id;

  Future<void> retry() async {
    if (isClosed) return;
    if (state case ProductDetailFailure(
      :final failure,
    ) when failure.isRecoverable) {
      emit(const ProductDetailLoading());
      await _load();
    }
  }

  Future<void> _load() async {
    try {
      final product = await _repository.getProductById(_id);
      if (!isClosed) emit(ProductDetailSuccess(product));
    } catch (error, stackTrace) {
      final failure = switch (error) {
        ServerFailure(statusCode: 404) => const ProductNotFoundFailure(),
        _ => reportUnexpectedFailure(error, stackTrace),
      };
      if (!isClosed) emit(ProductDetailFailure(failure));
    }
  }
}
