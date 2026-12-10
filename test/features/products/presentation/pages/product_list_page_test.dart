import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/core/widgets/empty_view.dart';
import 'package:shoplite/core/widgets/error_view.dart';
import 'package:shoplite/core/widgets/loading_view.dart';
import 'package:shoplite/features/products/domain/entities/product_page.dart';
import 'package:shoplite/features/products/domain/usecases/get_catalog_start.dart';
import 'package:shoplite/features/products/presentation/pages/product_list_page.dart';
import 'package:shoplite/features/products/presentation/widgets/product_card.dart';

import '../../../../support/fake_product_repository.dart';

Future<void> _showPage(WidgetTester tester, FakeProductRepository repository) =>
    tester.pumpWidget(
      MaterialApp(
        home: ProductListPage(
          getCatalogStart: GetCatalogStart(repository),
          onLogout: () {},
        ),
      ),
    );

void main() {
  testWidgets('empty results render the shared empty state', (tester) async {
    await _showPage(tester, FakeProductRepository());
    await tester.pumpAndSettle();

    expect(find.byType(EmptyView), findsOneWidget);
    expect(find.byType(ProductCard), findsNothing);
    expect(find.text('Sports'), findsNothing);
  });

  testWidgets('retry replaces an offline error with the product list', (
    tester,
  ) async {
    var offline = true;
    final retry = Completer<ProductPage>();
    final repository = FakeProductRepository(
      onGetProducts: () async {
        if (offline) throw const NetworkFailure();
        return retry.future;
      },
    );
    await _showPage(tester, repository);
    await tester.pumpAndSettle();

    expect(find.byType(ErrorView), findsOneWidget);
    expect(find.text(const NetworkFailure().message), findsOneWidget);
    final retryButton = find.text('Try again');
    final appBar = tester.widget<AppBar>(find.byType(AppBar));

    offline = false;
    await tester.tap(retryButton);
    await tester.tap(retryButton);
    await tester.tap(retryButton);
    await tester.pump();
    await tester.pump();

    expect(find.byType(LoadingView), findsOneWidget);
    expect(repository.productCalls, 2);
    expect(repository.categoryCalls, 2);

    retry.complete(catalogPage([catalogProduct()]));
    await tester.pumpAndSettle();

    expect(find.byType(ErrorView), findsNothing);
    expect(find.byType(LoadingView), findsNothing);
    expect(find.byType(ProductCard), findsOneWidget);
    expect(tester.widget<AppBar>(find.byType(AppBar)), same(appBar));
  });

  testWidgets('non-recoverable failures hide retry', (tester) async {
    await _showPage(
      tester,
      FakeProductRepository(
        onGetProducts: () async => throw const ParseFailure(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ErrorView), findsOneWidget);
    expect(find.text(const ParseFailure().message), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('the list builds keyed cards as they scroll into view', (
    tester,
  ) async {
    final products = List.generate(
      20,
      (index) => catalogProduct(id: index + 1),
    );
    await _showPage(
      tester,
      FakeProductRepository(onGetProducts: () async => catalogPage(products)),
    );
    await tester.pumpAndSettle();

    final list = tester.widget<ListView>(find.byType(ListView));
    expect(list.childrenDelegate, isA<SliverChildBuilderDelegate>());
    expect(find.byKey(const ValueKey(1)), findsOneWidget);

    final lastCard = find.byKey(const ValueKey(20));
    expect(lastCard, findsNothing);
    await tester.scrollUntilVisible(lastCard, 350);
    expect(tester.widget<ProductCard>(lastCard).product, same(products.last));
  });
}
