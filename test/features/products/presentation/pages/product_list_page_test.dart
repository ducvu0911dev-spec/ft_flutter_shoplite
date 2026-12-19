import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/core/widgets/empty_view.dart';
import 'package:shoplite/core/widgets/error_view.dart';
import 'package:shoplite/core/widgets/loading_view.dart';
import 'package:shoplite/core/widgets/offline_banner.dart';
import 'package:shoplite/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:shoplite/features/cart/presentation/bloc/cart_event.dart';
import 'package:shoplite/features/cart/presentation/bloc/cart_state.dart';
import 'package:shoplite/features/favorites/presentation/bloc/favorites_bloc.dart';
import 'package:shoplite/features/favorites/presentation/bloc/favorites_event.dart';
import 'package:shoplite/features/products/domain/entities/product_page.dart';
import 'package:shoplite/features/products/presentation/bloc/product_bloc.dart';
import 'package:shoplite/features/products/presentation/bloc/product_state.dart';
import 'package:shoplite/features/products/presentation/pages/product_list_page.dart';
import 'package:shoplite/features/products/presentation/widgets/product_card.dart';
import 'package:shoplite/features/products/presentation/widgets/product_grid_item.dart';
import 'package:shoplite/features/products/presentation/widgets/product_search_field.dart';

import '../../../../support/fake_cart_repository.dart';
import '../../../../support/fake_favorites_repository.dart';
import '../../../../support/fake_product_repository.dart';

Future<void> _showPage(
  WidgetTester tester,
  FakeProductRepository repository, {
  TextScaler? textScaler,
}) => tester.pumpWidget(
  MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) =>
            CartBloc(repository: FakeCartRepository())
              ..add(const CartStarted()),
      ),
      BlocProvider(
        create: (_) =>
            FavoritesBloc(repository: FakeFavoritesRepository())
              ..add(const FavoritesStarted()),
      ),
    ],
    child: MaterialApp(
      builder: textScaler == null
          ? null
          : (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: textScaler),
              child: child!,
            ),
      home: ProductListPage(repository: repository),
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

final _resultsView = find.byType(CustomScrollView);
final _offlineBanner = find.byType(OfflineBanner);
final _offlineRetry = find.descendant(
  of: _offlineBanner,
  matching: find.widgetWithText(TextButton, 'Retry'),
);
final _resultsList = find.descendant(
  of: _resultsView,
  matching: find.byType(SliverList),
);
final _resultsScrollable = find.descendant(
  of: _resultsView,
  matching: find.byType(Scrollable),
);

ScrollPosition _resultsPosition(WidgetTester tester) =>
    tester.state<ScrollableState>(_resultsScrollable).position;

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

  testWidgets(
    'offline pull-to-refresh and Retry keep products until recovery',
    (tester) async {
      final original = catalogProduct();
      final cached = catalogPage([original], isStale: true);
      final offlineRetry = Completer<ProductPage>();
      var calls = 0;
      final repository = FakeProductRepository(
        onGetProducts: () async => switch (++calls) {
          1 => catalogPage([original]),
          2 => cached,
          3 => offlineRetry.future,
          _ => catalogPage([catalogProduct(id: 2)]),
        },
      );
      await _showPage(tester, repository);
      await tester.pumpAndSettle();
      expect(_offlineBanner, findsNothing);

      await tester.drag(_resultsView, const Offset(0, 350));
      await tester.pumpAndSettle();
      expect(find.text('Offline – showing saved data'), findsOneWidget);
      expect(find.byKey(const ValueKey(1)), findsOneWidget);
      expect(find.byType(ErrorView), findsNothing);
      expect(find.byType(SnackBar), findsNothing);

      await tester.tap(find.byIcon(Icons.grid_view));
      await tester.pumpAndSettle();
      expect(find.byType(ProductGridItem), findsOneWidget);
      await tester.tap(_offlineRetry);
      await tester.pumpAndSettle();
      expect(tester.widget<TextButton>(_offlineRetry).onPressed, isNull);
      expect(find.byKey(const ValueKey(1)), findsOneWidget);

      offlineRetry.complete(cached);
      await tester.pumpAndSettle();
      expect(tester.widget<TextButton>(_offlineRetry).onPressed, isNotNull);
      expect(find.byKey(const ValueKey(1)), findsOneWidget);

      await tester.tap(_offlineRetry);
      await tester.pumpAndSettle();
      expect(_offlineBanner, findsNothing);
      expect(find.byKey(const ValueKey(1)), findsNothing);
      expect(find.byKey(const ValueKey(2)), findsOneWidget);
      expect(repository.forceRefreshFlags, [false, true, true, true]);
    },
  );

  testWidgets(
    'cached filters and pages show the banner and an uncached page can retry',
    (tester) async {
      late final FakeProductRepository repository;
      repository = FakeProductRepository(
        onGetProducts: () async {
          final (:skip, :query, :category) = repository.requests.last;
          if (query == 'unseen' || skip == 40) throw const NetworkFailure();
          final id = switch ((category, query, skip)) {
            ('sports', 'ball', 20) => 4,
            ('sports', 'ball', _) => 3,
            ('sports', _, _) => 2,
            _ => 1,
          };
          return ProductPage(
            items: [catalogProduct(id: id)],
            total: query == 'ball' ? 41 : 1,
            skip: skip,
            limit: 20,
            isStale: true,
          );
        },
      );
      await _showPage(tester, repository);
      await tester.pumpAndSettle();
      expect(_offlineBanner, findsOneWidget);
      expect(find.byKey(const ValueKey(1)), findsOneWidget);

      await tester.tap(find.text('Sports'));
      await tester.pumpAndSettle();
      expect(_offlineBanner, findsOneWidget);
      expect(find.byKey(const ValueKey(2)), findsOneWidget);

      await _search(tester, 'ball');
      await tester.pumpAndSettle();
      expect(_offlineBanner, findsOneWidget);
      expect(find.byKey(const ValueKey(3)), findsOneWidget);
      expect(find.byKey(const ValueKey(4)), findsOneWidget);
      final footerRetry = find.widgetWithText(TextButton, 'Retry').last;
      expect(footerRetry, findsOneWidget);
      expect(find.text(const NetworkFailure().message), findsOneWidget);
      await tester.tap(footerRetry);
      await tester.pumpAndSettle();
      expect(repository.requests.map((request) => request.skip), [
        0,
        0,
        0,
        20,
        40,
        40,
      ]);

      await _search(tester, 'unseen');
      await tester.pumpAndSettle();
      expect(find.byType(ErrorView), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(_offlineBanner, findsNothing);
      expect(find.byType(EmptyView), findsNothing);
    },
  );

  for (final failure in [const ServerFailure(404), const ParseFailure()]) {
    testWidgets(
      'banner Retry preserves cached results on ${failure.runtimeType}',
      (tester) async {
        var calls = 0;
        final repository = FakeProductRepository(
          onGetProducts: () async {
            if (++calls == 1) {
              return catalogPage([catalogProduct()], isStale: true);
            }
            throw failure;
          },
        );
        await _showPage(tester, repository);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey(1)), findsOneWidget);
        expect(_offlineRetry, findsOneWidget);

        await tester.tap(_offlineRetry);
        await tester.pumpAndSettle();
        expect(repository.forceRefreshFlags, [false, true]);
        expect(find.byType(ErrorView), findsNothing);
        expect(find.text(failure.message), findsOneWidget);
        expect(find.byKey(const ValueKey(1)), findsOneWidget);
        expect(_offlineBanner, findsOneWidget);
        expect(_offlineRetry, findsNothing);
      },
    );
  }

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

  for (final failure in [const TimeoutFailure(), const ServerFailure(503)]) {
    testWidgets('catalog Retry recovers from ${failure.runtimeType}', (
      tester,
    ) async {
      var calls = 0;
      final repository = FakeProductRepository(
        onGetProducts: () async {
          if (++calls == 1) throw failure;
          return catalogPage([catalogProduct()]);
        },
      );
      await _showPage(tester, repository);
      await tester.pumpAndSettle();
      expect(find.text(failure.message), findsOneWidget);
      expect(find.byType(LoadingView), findsNothing);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(ProductCard), findsOneWidget);
      expect(repository.productCalls, 2);
    });
  }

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
          widget is Text && widget.data == 'ShopLite') {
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
    expect(find.byType(SliverGrid), findsOneWidget);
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
    expect(find.byType(SliverGrid), findsNothing);
    expect(_toggle(tester).tooltip, 'Switch to grid view');
    expect(tester.widget<AppBar>(appBarFinder), same(appBar));
    expect(rebuiltOutsideResults, isEmpty);
    expect(bloc.state, same(state));
    expect(emissions, isEmpty);
    expect(repository.productCalls, 1);
    expect(repository.categoryCalls, 1);
  });

  testWidgets('cart quantity updates only the badge and caps its label', (
    tester,
  ) async {
    final product = catalogProduct(stock: 99);
    final secondProduct = catalogProduct(id: 2);
    final repository = FakeProductRepository(
      onGetProducts: () async => catalogPage([product, secondProduct]),
    );
    await _showPage(tester, repository, textScaler: const TextScaler.linear(2));
    await tester.pumpAndSettle();

    final cart = tester.element(find.byType(ProductListPage)).read<CartBloc>();
    final badge = find.byType(Badge);
    expect(tester.widget<Badge>(badge).isLabelVisible, isFalse);

    var badgeRebuilds = 0;
    final rebuiltCatalogWidgets = <Widget>[];
    final previousCallback = debugOnRebuildDirtyWidget;
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      final widget = element.widget;
      if (widget is BlocSelector<CartBloc, CartState, int>) badgeRebuilds++;
      if (widget is ProductListPage ||
          widget is AppBar ||
          widget is ProductCard ||
          widget is CustomScrollView ||
          widget is Text && widget.data == 'ShopLite') {
        rebuiltCatalogWidgets.add(widget);
      }
      previousCallback?.call(element, builtOnce);
    };
    addTearDown(() => debugOnRebuildDirtyWidget = previousCallback);

    for (var i = 0; i < 99; i++) {
      cart.add(CartItemAdded(product));
    }
    await tester.idle();
    await tester.pump();
    expect(
      find.descendant(of: badge, matching: find.text('99')),
      findsOneWidget,
    );
    cart.add(CartItemAdded(secondProduct));
    await tester.idle();
    await tester.pump();
    final cappedLabel = find.descendant(of: badge, matching: find.text('99+'));
    expect(cappedLabel, findsOneWidget);
    final appBarBounds = tester.getRect(find.byType(AppBar));
    final labelBounds = tester.getRect(cappedLabel);
    expect(labelBounds.left, greaterThanOrEqualTo(appBarBounds.left));
    expect(labelBounds.right, lessThanOrEqualTo(appBarBounds.right));
    expect(badgeRebuilds, 2);
    expect(rebuiltCatalogWidgets, isEmpty);
    expect(repository.productCalls, 1);

    cart.add(const CartCleared());
    await tester.idle();
    await tester.pump();
    expect(tester.widget<Badge>(badge).isLabelVisible, isFalse);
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

    final list = tester.widget<SliverList>(_resultsList);
    expect(list.delegate, isA<SliverChildBuilderDelegate>());
    final lastCard = find.byKey(const ValueKey(20));
    expect(lastCard, findsNothing);
    await tester.scrollUntilVisible(
      lastCard,
      350,
      scrollable: _resultsScrollable,
    );
    expect(tester.widget<ProductCard>(lastCard).product, same(products.last));
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.grid_view));
    await tester.pumpAndSettle();
    final gridFinder = find.byType(SliverGrid);
    final grid = tester.widget<SliverGrid>(gridFinder);
    expect(grid.delegate, isA<SliverChildBuilderDelegate>());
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
      scrollable: _resultsScrollable,
    );
    expect(
      tester.widget<ProductGridItem>(lastCard).product,
      same(products.last),
    );

    _resultsPosition(tester).jumpTo(0);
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
      expect(repository.requests.last, (
        skip: 0,
        query: null,
        category: 'sports',
      ));

      await tester.tap(find.text('Sports'));
      await tester.pumpAndSettle();
      expect(_chip(tester, 'All').selected, isTrue);
      expect(_chip(tester, 'Sports').selected, isFalse);
      expect(repository.requests.last, (skip: 0, query: null, category: null));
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
      final retainedCard = tester.widget<ProductCard>(find.byType(ProductCard));

      await tester.enterText(_searchField, 'ball');
      await tester.pump();
      expect(repository.productCalls, 2);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.byType(LoadingView), findsNothing);
      expect(find.text(original.title), findsOneWidget);
      expect(_chip(tester, 'Sports'), same(sportsChip));
      expect(tester.element(_resultsList), same(results));
      expect(
        tester.widget<ProductCard>(find.byType(ProductCard)),
        same(retainedCard),
      );

      await tester.pump(const Duration(milliseconds: 400));
      expect(repository.requests.last, (
        skip: 0,
        query: 'ball',
        category: 'sports',
      ));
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
    expect(repository.requests.last, (
      skip: 0,
      query: 'ball',
      category: 'sports',
    ));

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(_searchController(tester).text, isEmpty);
    expect(find.byTooltip('Clear search'), findsNothing);
    expect(_chip(tester, 'Sports').selected, isTrue);
    expect(repository.requests.last, (
      skip: 0,
      query: null,
      category: 'sports',
    ));

    await _search(tester, 'foot');
    await tester.pumpAndSettle();
    expect(repository.requests.last, (
      skip: 0,
      query: 'foot',
      category: 'sports',
    ));
    await _search(tester, '');
    await tester.pumpAndSettle();
    expect(_searchController(tester).text, isEmpty);
    expect(_chip(tester, 'Sports').selected, isTrue);
    expect(repository.requests.last, (
      skip: 0,
      query: null,
      category: 'sports',
    ));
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
      expect(repository.requests.last, (skip: 0, query: null, category: null));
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
      expect(repository.requests.last, (
        skip: 0,
        query: 'ball',
        category: 'sports',
      ));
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
      final scrollController = tester
          .widget<CustomScrollView>(_resultsView)
          .controller!;
      expect(
        tester.widget<TextField>(_searchField).textInputAction,
        TextInputAction.search,
      );

      await tester.tap(find.byIcon(Icons.grid_view));
      await tester.pumpAndSettle();
      expect(find.byType(SliverGrid), findsOneWidget);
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
      expect(() => scrollController.addListener(() {}), throwsFlutterError);
    },
  );

  for (final grid in [false, true]) {
    testWidgets(
      'paginates with a full-width footer and retries in ${grid ? 'grid' : 'list'}',
      (tester) async {
        final products = List.generate(
          20,
          (index) => catalogProduct(id: index + 1),
        );
        final nextPage = Completer<ProductPage>();
        var calls = 0;
        // The first attempt is held open so a scroll burst overlaps it.
        final repository = FakeProductRepository(
          onGetProducts: () async => switch (calls++) {
            0 => ProductPage(items: products, total: 21, skip: 0, limit: 20),
            1 => nextPage.future,
            _ => ProductPage(
              items: [catalogProduct(id: 21)],
              total: 21,
              skip: 20,
              limit: 20,
            ),
          },
        );
        await _showPage(tester, repository);
        await tester.pumpAndSettle();
        if (grid) {
          await tester.tap(find.byIcon(Icons.grid_view));
          await tester.pumpAndSettle();
        }
        expect(repository.productCalls, 1);
        expect(_resultsView, findsOneWidget);

        final lastOriginal = find.byKey(const ValueKey(20));
        await tester.scrollUntilVisible(
          lastOriginal,
          240,
          scrollable: _resultsScrollable,
        );
        final position = _resultsPosition(tester);
        position.jumpTo(position.maxScrollExtent);
        await tester.pump();
        position.jumpTo(position.maxScrollExtent - 10);
        position.jumpTo(position.maxScrollExtent);
        await tester.pump();

        final progress = find.byWidgetPredicate(
          (widget) =>
              widget is CircularProgressIndicator &&
              widget.semanticsLabel == 'Loading more products',
        );
        expect(progress, findsOneWidget);
        final footer = tester.renderObject<RenderSliverToBoxAdapter>(
          find.ancestor(
            of: progress,
            matching: find.byType(SliverToBoxAdapter),
          ),
        );
        expect(footer.child!.size.width, tester.getSize(_resultsView).width);
        expect(lastOriginal, findsOneWidget);
        expect(repository.requests.map((request) => request.skip), [0, 20]);

        nextPage.completeError(const NetworkFailure());
        await tester.pumpAndSettle();
        expect(lastOriginal, findsOneWidget);
        expect(find.text(const NetworkFailure().message), findsOneWidget);
        expect(find.byType(SnackBar), findsNothing);
        position.jumpTo(position.maxScrollExtent);
        await tester.pumpAndSettle();
        expect(repository.productCalls, 2);

        await tester.tap(find.widgetWithText(TextButton, 'Retry'));
        await tester.pumpAndSettle();
        position.jumpTo(position.maxScrollExtent);
        await tester.pumpAndSettle();
        expect(lastOriginal, findsOneWidget);
        expect(find.byKey(const ValueKey(21)), findsOneWidget);
        expect(find.text("You've reached the end"), findsOneWidget);
        expect(repository.requests.map((request) => request.skip), [0, 20, 20]);
      },
    );
  }

  testWidgets('a short landscape grid loads again after an empty page', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1000, 360);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    var calls = 0;
    final products = List.generate(5, (index) => catalogProduct(id: index + 1));
    final repository = FakeProductRepository(
      onGetProducts: () async => switch (calls++) {
        0 => ProductPage(items: products, total: 41, skip: 0, limit: 20),
        1 => ProductPage(items: [], total: 41, skip: 20, limit: 20),
        _ => ProductPage(
          items: [catalogProduct(id: 6)],
          total: 41,
          skip: 40,
          limit: 20,
        ),
      },
    );
    await _showPage(tester, repository);
    await tester.pumpAndSettle();
    expect(repository.productCalls, 1);

    await tester.tap(find.byIcon(Icons.grid_view));
    await tester.pumpAndSettle();
    expect(repository.requests.map((request) => request.skip), [0, 20, 40]);
    expect(find.byType(SliverGrid), findsOneWidget);
    final finalProduct = find.byKey(const ValueKey(6));
    await tester.scrollUntilVisible(
      finalProduct,
      100,
      scrollable: _resultsScrollable,
    );
    expect(finalProduct, findsOneWidget);
  });

  testWidgets(
    'pull-to-refresh waits, reports failure, and replaces on success',
    (tester) async {
      final failedRefresh = Completer<ProductPage>();
      final successfulRefresh = Completer<ProductPage>();
      var calls = 0;
      final repository = FakeProductRepository(
        onGetProducts: () async => switch (calls++) {
          0 || 1 || 2 => catalogPage([catalogProduct()]),
          3 => failedRefresh.future,
          _ => successfulRefresh.future,
        },
      );
      await _showPage(tester, repository);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sports'));
      await tester.pumpAndSettle();
      await _search(tester, 'ball');
      await tester.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();

      Future<void> pullToRefresh() async {
        await tester.drag(_resultsView, const Offset(0, 350));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byType(RefreshProgressIndicator), findsOneWidget);
        expect(find.byKey(const ValueKey(1)), findsOneWidget);
        expect(repository.requests.last, (
          skip: 0,
          query: 'ball',
          category: 'sports',
        ));
      }

      await pullToRefresh();
      expect(repository.productCalls, 4);
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(RefreshProgressIndicator), findsOneWidget);
      failedRefresh.completeError(const NetworkFailure());
      await tester.pumpAndSettle();
      expect(find.byType(RefreshProgressIndicator), findsNothing);
      expect(find.byKey(const ValueKey(1)), findsOneWidget);
      expect(
        find.widgetWithText(SnackBar, const NetworkFailure().message),
        findsOneWidget,
      );

      await tester.tap(find.widgetWithText(SnackBarAction, 'Retry'));
      await tester.pump();
      expect(repository.productCalls, 5);
      successfulRefresh.complete(catalogPage([catalogProduct(id: 2)]));
      await tester.pumpAndSettle();
      expect(find.byType(RefreshProgressIndicator), findsNothing);
      expect(find.byKey(const ValueKey(1)), findsNothing);
      expect(find.byKey(const ValueKey(2)), findsOneWidget);
    },
  );

  testWidgets('a pagination parse failure preserves results and hides Retry', (
    tester,
  ) async {
    var calls = 0;
    final repository = FakeProductRepository(
      onGetProducts: () async {
        if (++calls > 1) throw const ParseFailure();
        return ProductPage(
          items: [catalogProduct()],
          total: 21,
          skip: 0,
          limit: 20,
        );
      },
    );
    await _showPage(tester, repository);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey(1)), findsOneWidget);
    expect(find.text(const ParseFailure().message), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(repository.requests.map((request) => request.skip), [0, 20]);
  });

  testWidgets('an empty catalog can be pulled to refresh', (tester) async {
    var firstLoad = true;
    final repository = FakeProductRepository(
      onGetProducts: () async {
        if (!firstLoad) return catalogPage([catalogProduct()]);
        firstLoad = false;
        return catalogPage([]);
      },
    );
    await _showPage(tester, repository);
    await tester.pumpAndSettle();
    expect(find.byType(EmptyView), findsOneWidget);

    await tester.drag(_resultsView, const Offset(0, 350));
    await tester.pumpAndSettle();
    expect(repository.requests.map((request) => request.skip), [0, 0]);
    expect(find.byType(EmptyView), findsNothing);
    expect(find.byType(ProductCard), findsOneWidget);
  });
}
