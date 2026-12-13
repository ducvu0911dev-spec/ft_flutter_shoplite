import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/features/products/domain/entities/product.dart';
import 'package:shoplite/features/products/presentation/cubit/product_detail_cubit.dart';

import '../../../../support/fake_product_repository.dart';

void main() {
  test('starts loading at creation and emits the requested product', () async {
    final pending = Completer<Product>();
    final product = catalogProduct(id: 42);
    final repository = FakeProductRepository(
      onGetProductById: (_) => pending.future,
    );
    final cubit = ProductDetailCubit(repository: repository, id: 42);
    addTearDown(cubit.close);

    expect(cubit.state, isA<ProductDetailLoading>());
    expect(repository.detailRequests, [42]);
    final states = expectLater(
      cubit.stream,
      emits(
        isA<ProductDetailSuccess>().having(
          (s) => s.product,
          'product',
          product,
        ),
      ),
    );
    pending.complete(product);
    await states;
  });

  test('emits a failure and retries the same id after reconnecting', () async {
    final offline = Completer<Product>();
    final product = catalogProduct(id: 42);
    final repository = FakeProductRepository(
      onGetProductById: (_) =>
          offline.isCompleted ? Future.value(product) : offline.future,
    );
    final cubit = ProductDetailCubit(repository: repository, id: 42);
    addTearDown(cubit.close);

    final failure = expectLater(
      cubit.stream,
      emits(
        isA<ProductDetailFailure>().having(
          (s) => s.failure,
          'failure',
          const NetworkFailure(),
        ),
      ),
    );
    offline.completeError(const NetworkFailure());
    await failure;

    final retry = expectLater(
      cubit.stream,
      emitsInOrder([isA<ProductDetailLoading>(), isA<ProductDetailSuccess>()]),
    );
    await cubit.retry();
    await retry;
    expect(repository.detailRequests, [42, 42]);
  });

  test('ignores a request that finishes after the route closes', () async {
    final pending = Completer<Product>();
    final repository = FakeProductRepository(
      onGetProductById: (_) => pending.future,
    );
    final cubit = ProductDetailCubit(repository: repository, id: 42);
    await cubit.close();
    pending.complete(catalogProduct(id: 42));
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state, isA<ProductDetailLoading>());
  });
}
