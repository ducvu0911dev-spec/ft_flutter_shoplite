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

Future<void> _showPage(
  WidgetTester tester,
  FakeProductRepository repository, {
  TextScaler? textScaler,
}) => tester.pumpWidget(
  MaterialApp(
    builder: textScaler == null
        ? null
        : (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: textScaler),
            child: child!,
          ),
    home: ProductListPage(
      getCatalogStart: GetCatalogStart(repository),
      onLogout: () {},
    ),
  ),
);

// Models Android's nonlinear scaling where large font sizes grow less.
class _NonlinearTextScaler extends TextScaler {
  const _NonlinearTextScaler();

  @override
  double scale(double fontSize) => fontSize <= 24 ? fontSize * 1.3 : fontSize;

  @override
  double get textScaleFactor => 1.3;
}

void main() {
  testWidgets('empty results render the shared empty state', (tester) async {
    await _showPage(tester, FakeProductRepository());
    await tester.pumpAndSettle();

    expect(find.byType(EmptyView), findsOneWidget);
    expect(find.byType(ProductCard), findsNothing);
    expect(find.text('Sports'), findsNothing);
  });

  testWidgets('retry replaces an offline error with the product grid', (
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

  testWidgets('the grid adapts its columns and lazily builds keyed cards', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 720);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final products = List.generate(
      20,
      (index) => catalogProduct(
        id: index + 1,
        title: 'Product ${index + 1} with a title that takes multiple lines',
      ),
    );
    await _showPage(
      tester,
      FakeProductRepository(onGetProducts: () async => catalogPage(products)),
      textScaler: const _NonlinearTextScaler(),
    );
    await tester.pumpAndSettle();

    final gridFinder = find.byType(GridView);
    final grid = tester.widget<GridView>(gridFinder);
    expect(grid.childrenDelegate, isA<SliverChildBuilderDelegate>());
    final firstCard = find.byKey(const ValueKey(1));
    final secondCard = find.byKey(const ValueKey(2));
    final thirdCard = find.byKey(const ValueKey(3));
    final firstRow = tester.getTopLeft(firstCard).dy;
    expect(tester.getTopLeft(secondCard).dy, firstRow);
    expect(tester.getTopLeft(thirdCard).dy, greaterThan(firstRow));
    expect(tester.takeException(), isNull);

    final lastCard = find.byKey(const ValueKey(20));
    expect(lastCard, findsNothing);
    await tester.scrollUntilVisible(lastCard, 350);
    expect(tester.widget<ProductCard>(lastCard).product, same(products.last));

    tester.view.physicalSize = const Size(800, 720);
    tester.state<ScrollableState>(find.byType(Scrollable)).position.jumpTo(0);
    await tester.pumpAndSettle();
    final widerGrid = tester.widget<GridView>(gridFinder);
    final delegate =
        widerGrid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 4);
    expect(tester.takeException(), isNull);
  });
}
