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
import 'package:shoplite/features/products/presentation/bloc/product_bloc.dart';
import 'package:shoplite/features/products/presentation/bloc/product_state.dart';
import 'package:shoplite/features/products/presentation/pages/product_list_page.dart';
import 'package:shoplite/features/products/presentation/widgets/product_card.dart';
import 'package:shoplite/features/products/presentation/widgets/product_grid_item.dart';
import 'package:shoplite/features/products/presentation/widgets/product_search_field.dart';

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
    home: ProductListPage(repository: repository, onLogout: () {}),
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

final _resultsList = find.byWidgetPredicate(
  (widget) => widget is ListView && widget.scrollDirection == Axis.vertical,
);

Finder _resultsScrollable(Finder results) =>
    find.descendant(of: results, matching: find.byType(Scrollable));

final _searchField = find.descendant(
  of: find.byType(ProductSearchField),
  matching: find.byType(TextField),
);

TextEditingController _searchController(WidgetTester tester) =>
    tester.widget<TextField>(_searchField).controller!;

ChoiceChip _chip(WidgetTester tester, String label) =>
    tester.widget(find.widgetWithText(ChoiceChip, label));

Future<void> _search(WidgetTester tester, String query) async {
  await tester.enterText(_searchField, query);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('empty results render the shared empty state', (tester) async {
    await _showPage(tester, FakeProductRepository());
    await tester.pumpAndSettle();

    expect(find.byType(EmptyView), findsOneWidget);
    expect(find.byType(ProductCard), findsNothing);
    expect(_chip(tester, 'All').selected, isTrue);
    expect(_chip(tester, 'Sports').selected, isFalse);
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
    expect(_searchField, findsNothing);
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

    expect(_resultsList, findsOneWidget);
    expect(find.byKey(const ValueKey(1)), findsOneWidget);
    expect(_toggle(tester).tooltip, 'Switch to grid view');

    await tester.tap(find.byIcon(Icons.grid_view));
    await tester.pump();
    expect(_resultsList, findsNothing);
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
    expect(_resultsList, findsOneWidget);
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

    final list = tester.widget<ListView>(_resultsList);
    expect(list.childrenDelegate, isA<SliverChildBuilderDelegate>());
    final lastCard = find.byKey(const ValueKey(20));
    expect(lastCard, findsNothing);
    await tester.scrollUntilVisible(
      lastCard,
      350,
      scrollable: _resultsScrollable(_resultsList),
    );
    expect(tester.widget<ProductCard>(lastCard).product, same(products.last));
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.grid_view));
    await tester.pumpAndSettle();
    final gridFinder = find.byType(GridView);
    final grid = tester.widget<GridView>(gridFinder);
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
    await tester.scrollUntilVisible(
      lastCard,
      350,
      scrollable: _resultsScrollable(gridFinder),
    );
    expect(
      tester.widget<ProductGridItem>(lastCard).product,
      same(products.last),
    );

    tester
        .state<ScrollableState>(_resultsScrollable(gridFinder))
        .position
        .jumpTo(0);
    tester.view.physicalSize = const Size(430, 800);
    await tester.pumpAndSettle();
    expectColumns(2);

    tester.view.physicalSize = const Size(640, 360);
    await tester.pumpAndSettle();
    expectColumns(3);
  });

  testWidgets(
    'category chips are keyed and tapping the selection selects All',
    (tester) async {
      final repository = FakeProductRepository(
        onGetProducts: () async => catalogPage([catalogProduct()]),
      );
      await _showPage(tester, repository);
      await tester.pumpAndSettle();

      final row = tester.widget<ListView>(
        find.byWidgetPredicate(
          (widget) =>
              widget is ListView && widget.scrollDirection == Axis.horizontal,
        ),
      );
      expect(row.childrenDelegate, isA<SliverChildBuilderDelegate>());
      expect(find.byKey(const ValueKey('sports')), findsOneWidget);
      expect(_chip(tester, 'All').selected, isTrue);

      await tester.tap(find.text('Sports'));
      await tester.pumpAndSettle();
      expect(_chip(tester, 'All').selected, isFalse);
      expect(_chip(tester, 'Sports').selected, isTrue);
      expect(repository.requests.last, (query: null, category: 'sports'));

      await tester.tap(find.text('Sports'));
      await tester.pumpAndSettle();
      expect(_chip(tester, 'All').selected, isTrue);
      expect(_chip(tester, 'Sports').selected, isFalse);
      expect(repository.requests.last, (query: null, category: null));
      expect(repository.productCalls, 3);
    },
  );

  testWidgets(
    'combined search retains results until the filtered page arrives',
    (tester) async {
      final pending = Completer<ProductPage>();
      final original = catalogProduct();
      final match = catalogProduct(id: 2, title: 'Basketball');
      late final FakeProductRepository repository;
      repository = FakeProductRepository(
        onGetProducts: () async => repository.requests.last.query == null
            ? catalogPage([original])
            : pending.future,
      );
      await _showPage(tester, repository);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sports'));
      await tester.pumpAndSettle();
      final sportsChip = _chip(tester, 'Sports');
      final results = tester.element(_resultsList);

      await tester.enterText(_searchField, 'ball');
      await tester.pump();
      expect(repository.productCalls, 2);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.byType(LoadingView), findsNothing);
      expect(find.text(original.title), findsOneWidget);
      expect(_chip(tester, 'Sports'), same(sportsChip));
      expect(tester.element(_resultsList), same(results));

      await tester.pump(const Duration(milliseconds: 400));
      expect(repository.requests.last, (query: 'ball', category: 'sports'));
      expect(find.text(original.title), findsOneWidget);
      pending.complete(catalogPage([match]));
      await tester.pumpAndSettle();

      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.text(original.title), findsNothing);
      expect(find.text(match.title), findsOneWidget);
      expect(tester.element(_resultsList), same(results));
    },
  );

  testWidgets('clearing the search or deleting its text keeps the category', (
    tester,
  ) async {
    final repository = FakeProductRepository(
      onGetProducts: () async => catalogPage([catalogProduct()]),
    );
    await _showPage(tester, repository);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sports'));
    await tester.pumpAndSettle();

    await _search(tester, 'ball');
    await tester.pumpAndSettle();
    expect(repository.requests.last, (query: 'ball', category: 'sports'));

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(_searchController(tester).text, isEmpty);
    expect(find.byTooltip('Clear search'), findsNothing);
    expect(_chip(tester, 'Sports').selected, isTrue);
    expect(repository.requests.last, (query: null, category: 'sports'));

    await _search(tester, 'foot');
    await tester.pumpAndSettle();
    expect(repository.requests.last, (query: 'foot', category: 'sports'));
    await _search(tester, '');
    await tester.pumpAndSettle();
    expect(_searchController(tester).text, isEmpty);
    expect(_chip(tester, 'Sports').selected, isTrue);
    expect(repository.requests.last, (query: null, category: 'sports'));
    expect(repository.productCalls, 6);
  });

  testWidgets(
    'empty results show the query and clear both filters with one load',
    (tester) async {
      late final FakeProductRepository repository;
      repository = FakeProductRepository(
        onGetProducts: () async => catalogPage(
          repository.requests.last.query == null ? [catalogProduct()] : [],
        ),
      );
      await _showPage(tester, repository);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sports'));
      await tester.pumpAndSettle();
      await _search(tester, 'missing');
      await tester.pumpAndSettle();

      expect(find.byType(EmptyView), findsOneWidget);
      expect(find.text('No products match “missing”.'), findsOneWidget);
      expect(_chip(tester, 'Sports').selected, isTrue);

      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();
      expect(_searchController(tester).text, isEmpty);
      expect(_chip(tester, 'All').selected, isTrue);
      expect(repository.requests.last, (query: null, category: null));
      expect(repository.productCalls, 4);
      expect(find.byType(ProductCard), findsOneWidget);
      expect(find.byType(EmptyView), findsNothing);
    },
  );

  testWidgets(
    'filter failure keeps the controls and retry sends both filters',
    (tester) async {
      var failSearch = true;
      late final FakeProductRepository repository;
      repository = FakeProductRepository(
        onGetProducts: () async {
          if (failSearch && repository.requests.last.query != null) {
            throw const NetworkFailure();
          }
          return catalogPage([catalogProduct()]);
        },
      );
      await _showPage(tester, repository);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sports'));
      await tester.pumpAndSettle();
      await _search(tester, 'ball');
      await tester.pumpAndSettle();

      expect(find.byType(ErrorView), findsOneWidget);
      expect(find.byType(LoadingView), findsNothing);
      expect(_searchController(tester).text, 'ball');
      expect(_chip(tester, 'Sports').selected, isTrue);

      failSearch = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorView), findsNothing);
      expect(find.byType(ProductCard), findsOneWidget);
      expect(repository.requests.last, (query: 'ball', category: 'sports'));
      expect(repository.productCalls, 4);
      expect(repository.categoryCalls, 1);
    },
  );

  testWidgets(
    'search text survives layout changes and is disposed with the page',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 720);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);

      await _showPage(
        tester,
        FakeProductRepository(
          onGetProducts: () async => catalogPage([catalogProduct()]),
        ),
        textScaler: const _NonlinearTextScaler(),
      );
      await tester.pumpAndSettle();
      await _search(tester, 'ball');
      await tester.pumpAndSettle();
      final controller = _searchController(tester);
      expect(
        tester.widget<TextField>(_searchField).textInputAction,
        TextInputAction.search,
      );

      await tester.tap(find.byIcon(Icons.grid_view));
      await tester.pumpAndSettle();
      expect(find.byType(GridView), findsOneWidget);
      expect(_searchController(tester), same(controller));
      expect(controller.text, 'ball');

      tester.view.physicalSize = const Size(640, 360);
      tester.view.viewInsets = const FakeViewPadding(bottom: 220);
      await tester.pumpAndSettle();
      expect(_searchController(tester), same(controller));
      expect(controller.text, 'ball');
      expect(tester.takeException(), isNull);

      await tester.tap(find.byIcon(Icons.view_list));
      await tester.pumpAndSettle();
      expect(_resultsList, findsOneWidget);
      expect(controller.text, 'ball');

      await tester.pumpWidget(const SizedBox.shrink());
      expect(() => controller.addListener(() {}), throwsFlutterError);
    },
  );
}
