import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/features/products/data/models/product_page_dto.dart';
import 'package:shoplite/features/products/domain/entities/category.dart';
import 'package:shoplite/features/products/domain/entities/product_page.dart';
import 'package:shoplite/features/products/domain/repositories/product_repository.dart';
import 'package:shoplite/features/products/presentation/bloc/product_bloc.dart';
import 'package:shoplite/features/products/presentation/bloc/product_event.dart';
import 'package:shoplite/features/products/presentation/bloc/product_state.dart';

import '../../../../support/shop20_catalog_fixture.dart';

class _MockProductRepository extends Mock implements ProductRepository {}

void main() {
  const categories = [
    Category(slug: 'home-decoration', displayName: 'Home Decoration'),
  ];
  late _MockProductRepository repository;
  late ProductPage page;

  setUp(() {
    repository = _MockProductRepository();
    page = ProductPageDto.decodeResponse(shop20PageJson());
    when(() => repository.getCategories()).thenAnswer((_) async => categories);
  });

  blocTest<ProductBloc, ProductState>(
    'emits [loading, success] with products and categories on initial load',
    // Arrange.
    setUp: () {
      when(
        () => repository.getProducts(limit: 20, skip: 0),
      ).thenAnswer((_) async => page);
    },
    build: () => ProductBloc(repository: repository),
    // Act.
    act: (bloc) => bloc.add(const ProductsStarted()),
    // Assert every state field through Freezed equality.
    expect: () => [
      const ProductState(status: ProductStatus.loading),
      ProductState(
        status: ProductStatus.success,
        products: page.items,
        categories: categories,
        hasLoadedCatalog: true,
        nextSkip: 20,
      ),
    ],
    verify: (_) {
      verify(() => repository.getProducts(limit: 20, skip: 0)).called(1);
      verify(() => repository.getCategories()).called(1);
      verifyNoMoreInteractions(repository);
    },
  );

  blocTest<ProductBloc, ProductState>(
    'emits [loading, failure] when the product repository fails',
    // Arrange.
    setUp: () {
      when(
        () => repository.getProducts(limit: 20, skip: 0),
      ).thenAnswer((_) async => throw const NetworkFailure());
    },
    build: () => ProductBloc(repository: repository),
    // Act.
    act: (bloc) => bloc.add(const ProductsStarted()),
    // Assert.
    expect: () => [
      const ProductState(status: ProductStatus.loading),
      const ProductState(
        status: ProductStatus.failure,
        failure: NetworkFailure(),
      ),
    ],
    verify: (_) {
      verify(() => repository.getProducts(limit: 20, skip: 0)).called(1);
      // Startup requests both endpoints even when the product request fails.
      verify(() => repository.getCategories()).called(1);
      verifyNoMoreInteractions(repository);
    },
  );

  blocTest<ProductBloc, ProductState>(
    'emits [loading, empty] when the initial page has no products',
    // Arrange.
    setUp: () {
      when(() => repository.getProducts(limit: 20, skip: 0)).thenAnswer(
        (_) async => ProductPage(items: const [], total: 0, skip: 0, limit: 20),
      );
    },
    build: () => ProductBloc(repository: repository),
    // Act.
    act: (bloc) => bloc.add(const ProductsStarted()),
    // Assert.
    expect: () => [
      const ProductState(status: ProductStatus.loading),
      const ProductState(
        status: ProductStatus.empty,
        categories: categories,
        hasLoadedCatalog: true,
        nextSkip: 20,
      ),
    ],
    verify: (_) {
      verify(() => repository.getProducts(limit: 20, skip: 0)).called(1);
      verify(() => repository.getCategories()).called(1);
      verifyNoMoreInteractions(repository);
    },
  );
}
