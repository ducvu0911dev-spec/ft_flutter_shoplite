import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/core/widgets/empty_view.dart';
import 'package:shoplite/core/widgets/error_view.dart';
import 'package:shoplite/core/widgets/loading_view.dart';
import 'package:shoplite/features/products/domain/entities/product_page.dart';
import 'package:shoplite/features/products/domain/usecases/get_catalog_start.dart';
import 'package:shoplite/features/products/presentation/bloc/product_bloc.dart';
import 'package:shoplite/features/products/presentation/bloc/product_state.dart';
import 'package:shoplite/features/products/presentation/pages/product_list_page.dart';
import 'package:shoplite/features/products/presentation/widgets/product_card.dart';
import 'package:shoplite/features/products/presentation/widgets/product_grid_item.dart';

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

IconButton _toggle(WidgetTester tester) =>
    tester.widget(find.widgetWithIcon(IconButton, Icons.grid_view));

void main() {
  testWidgets('empty results render the shared empty state', (tester) async {
    await _showPage(tester, FakeProductRepository());
    await tester.pumpAndSettle();

    expect(find.byType(EmptyView), findsOneWidget);
    expect(find.byType(ProductCard), findsNothing);
    expect(find.text('Sports'), findsNothing);
    expect(_toggle(tester).onPressed, isNull);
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
    expect(_toggle(tester).onPressed, isNull);
    final retryButton = find.text('Try again');
    final appBar = tester.widget<AppBar>(find.byType(AppBar));

    offline = false;
    await tester.tap(retryButton);
    await tester.tap(retryButton);
    await tester.tap(retryButton);
    await tester.pump();
    await tester.pump();

    expect(find.byType(LoadingView), findsOneWidget);
    expect(_toggle(tester).onPressed, isNull);
    expect(repository.productCalls, 2);
    expect(repository.categoryCalls, 2);

    retry.complete(catalogPage([catalogProduct()]));
    await tester.pumpAndSettle();

    expect(find.byType(ErrorView), findsNothing);
    expect(find.byType(LoadingView), findsNothing);
    expect(find.byType(ProductCard), findsOneWidget);
    expect(_toggle(tester).onPressed, isNotNull);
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

  testWidgets('switches layouts without emitting product state or reloading', (
    tester,
  ) async {
    final repository = FakeProductRepository(
      onGetProducts: () async => catalogPage([catalogProduct()]),
    );
    await _showPage(tester, repository);
    await tester.pumpAndSettle();

    final appBarFinder = find.byType(AppBar);
    final appBar = tester.widget<AppBar>(appBarFinder);
    final bloc = tester.element(appBarFinder).read<ProductBloc>();
    final state = bloc.state;
    final emissions = <ProductState>[];
    final subscription = bloc.stream.listen(emissions.add);
    addTearDown(subscription.cancel);

    final rebuiltOutsideResults = <Widget>[];
    final previousCallback = debugOnRebuildDirtyWidget;
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      final widget = element.widget;
      if (widget is ProductListPage ||
          widget is AppBar ||
          widget is Text &&
              (widget.data == 'ShopLite' || widget.data == 'Log out')) {
        rebuiltOutsideResults.add(widget);
      }
      previousCallback?.call(element, builtOnce);
    };
    addTearDown(() => debugOnRebuildDirtyWidget = previousCallback);

    expect(find.byType(ListView), findsOneWidget);
    expect(find.byKey(const ValueKey(1)), findsOneWidget);
    expect(_toggle(tester).tooltip, 'Switch to grid view');

    await tester.tap(find.byIcon(Icons.grid_view));
    await tester.pump();
    expect(find.byType(ListView), findsNothing);
    expect(find.byType(GridView), findsOneWidget);
    expect(find.byKey(const ValueKey(1)), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.view_list))
          .tooltip,
      'Switch to list view',
    );

    await tester.tap(find.byIcon(Icons.view_list));
    await tester.pumpAndSettle();
    expect(find.byType(ListView), findsOneWidget);
    expect(find.byType(GridView), findsNothing);
    expect(_toggle(tester).tooltip, 'Switch to grid view');
    expect(tester.widget<AppBar>(appBarFinder), same(appBar));
    expect(rebuiltOutsideResults, isEmpty);
    expect(bloc.state, same(state));
    expect(emissions, isEmpty);
    expect(repository.productCalls, 1);
    expect(repository.categoryCalls, 1);
  });

  testWidgets('both layouts lazily build keyed products and fit scaled text', (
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
        title:
            'Product ${index + 1} with a long title that takes multiple lines '
            'and needs to truncate on both cards',
      ),
    );
    await _showPage(
      tester,
      FakeProductRepository(onGetProducts: () async => catalogPage(products)),
      textScaler: const _NonlinearTextScaler(),
    );
    await tester.pumpAndSettle();

    final list = tester.widget<ListView>(find.byType(ListView));
    expect(list.childrenDelegate, isA<SliverChildBuilderDelegate>());
    final lastCard = find.byKey(const ValueKey(20));
    expect(lastCard, findsNothing);
    await tester.scrollUntilVisible(lastCard, 350);
    expect(tester.widget<ProductCard>(lastCard).product, same(products.last));
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.grid_view));
    await tester.pumpAndSettle();
    final grid = tester.widget<GridView>(find.byType(GridView));
    expect(grid.childrenDelegate, isA<SliverChildBuilderDelegate>());
    expect(grid.gridDelegate, isA<SliverGridDelegateWithMaxCrossAxisExtent>());

    void expectColumns(int columns) {
      final sliver = tester.renderObject<RenderSliverGrid>(
        find.byType(SliverGrid),
      );
      final layout =
          sliver.gridDelegate.getLayout(sliver.constraints)
              as SliverGridRegularTileLayout;
      expect(layout.crossAxisCount, columns);
      expect(tester.takeException(), isNull);
    }

    expectColumns(2);
    expect(lastCard, findsNothing);
    await tester.scrollUntilVisible(lastCard, 350);
    expect(
      tester.widget<ProductGridItem>(lastCard).product,
      same(products.last),
    );

    tester.state<ScrollableState>(find.byType(Scrollable)).position.jumpTo(0);
    tester.view.physicalSize = const Size(430, 800);
    await tester.pumpAndSettle();
    expectColumns(2);

    tester.view.physicalSize = const Size(640, 360);
    await tester.pumpAndSettle();
    expectColumns(3);
  });
}
