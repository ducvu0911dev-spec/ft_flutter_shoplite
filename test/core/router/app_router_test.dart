import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/core/router/app_router.dart';
import 'package:shoplite/core/router/app_routes.dart';
import 'package:shoplite/core/router/auth_route_guard.dart';
import 'package:shoplite/core/widgets/app_button.dart';
import 'package:shoplite/core/widgets/error_view.dart';
import 'package:shoplite/core/widgets/loading_view.dart';
import 'package:shoplite/core/widgets/splash_page.dart';
import 'package:shoplite/core/widgets/widget_showcase_page.dart';
import 'package:shoplite/features/auth/domain/entities/auth_user.dart';
import 'package:shoplite/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:shoplite/features/auth/presentation/bloc/auth_event.dart';
import 'package:shoplite/features/auth/presentation/pages/login_page.dart';
import 'package:shoplite/features/cart/domain/entities/cart_item.dart';
import 'package:shoplite/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:shoplite/features/cart/presentation/bloc/cart_event.dart';
import 'package:shoplite/features/cart/presentation/pages/cart_page.dart';
import 'package:shoplite/features/favorites/presentation/pages/favorites_page.dart';
import 'package:shoplite/features/favorites/presentation/widgets/favorite_button.dart';
import 'package:shoplite/features/products/domain/entities/product.dart';
import 'package:shoplite/features/products/domain/entities/product_page.dart';
import 'package:shoplite/features/products/presentation/pages/product_detail_page.dart';
import 'package:shoplite/features/products/presentation/pages/product_list_page.dart';
import 'package:shoplite/features/products/presentation/widgets/product_grid_item.dart';
import 'package:shoplite/features/products/presentation/widgets/product_card.dart';
import 'package:shoplite/features/settings/domain/entities/app_theme_mode.dart';
import 'package:shoplite/features/settings/presentation/pages/settings_page.dart';
import 'package:shoplite/main.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/fake_cart_repository.dart';
import '../../support/fake_favorites_repository.dart';
import '../../support/fake_order_repository.dart';
import '../../support/fake_product_repository.dart';
import '../../support/fake_settings_repository.dart';

GoRouter _router(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Scaffold).last));

Future<void> _showApp(
  WidgetTester tester,
  FakeAuthRepository repository, {
  String location = AppRoutes.home,
  FakeProductRepository? products,
  FakeCartRepository? cart,
  FakeFavoritesRepository? favorites,
}) async {
  await tester.pumpWidget(
    ShopLiteApp(
      authRepository: repository,
      productRepository: products ?? FakeProductRepository(),
      cartRepository: cart ?? FakeCartRepository(),
      orderRepository: FakeOrderRepository(),
      favoritesRepository: favorites ?? FakeFavoritesRepository(),
      settingsRepository: FakeSettingsRepository(),
      initialThemeMode: AppThemeMode.system,
      initialLocation: location,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _login(WidgetTester tester) async {
  await _submitLogin(tester);
  await tester.pumpAndSettle();
}

Future<void> _submitLogin(WidgetTester tester) async {
  await tester.enterText(
    find.byType(TextFormField).at(0),
    'test@example.invalid',
  );
  await tester.enterText(find.byType(TextFormField).at(1), 'test-password');
  await tester.tap(find.text('Sign in'));
}

Future<void> _openShowcase(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Developer tools'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Open widget showcase'));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

Future<void> _openSettings(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(NavigationDestination, 'Setting'));
  await tester.pumpAndSettle();
  expect(find.byType(SettingsPage), findsOneWidget);
}

void main() {
  testWidgets('unknown status shows splash until restoration completes', (
    tester,
  ) async {
    final pending = Completer<AuthUser?>();
    final repository = FakeAuthRepository()..onRestore = () => pending.future;
    await tester.pumpWidget(
      ShopLiteApp(
        authRepository: repository,
        productRepository: FakeProductRepository(),
        cartRepository: FakeCartRepository(),
        orderRepository: FakeOrderRepository(),
        favoritesRepository: FakeFavoritesRepository(),
        settingsRepository: FakeSettingsRepository(),
        initialThemeMode: AppThemeMode.system,
      ),
    );
    await tester.pump();
    expect(find.byType(SplashPage), findsOneWidget);
    expect(find.byType(LoginPage), findsNothing);
    expect(find.byType(ProductListPage), findsNothing);
    expect(
      _router(tester).routeInformationProvider.value.uri.path,
      AppRoutes.splash,
    );
    pending.complete(null);
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(repository.restoreCalls, 1);
  });

  testWidgets('successful login redirects home without a login back entry', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    final catalog = Completer<ProductPage>();
    final products = FakeProductRepository(onGetProducts: () => catalog.future);
    await _showApp(tester, repository, products: products);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(products.productCalls, 0);
    final router = _router(tester);
    await _submitLogin(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LoadingView), findsOneWidget);
    expect(products.productCalls, 1);

    catalog.complete(catalogPage([catalogProduct()]));
    await tester.pumpAndSettle();
    expect(find.byType(LoadingView), findsNothing);
    expect(find.byType(ProductCard), findsOneWidget);
    expect(find.byType(ProductListPage), findsOneWidget);
    expect(find.byType(LoginPage, skipOffstage: false), findsNothing);
    expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
    expect(router.canPop(), false);
    expect(repository.loginCalls, 1);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsNothing);
  });

  testWidgets(
    'logout from settings redirects login without a protected back entry',
    (tester) async {
      final repository = FakeAuthRepository(user: authTestUser);
      await _showApp(tester, repository);
      final router = _router(tester);
      expect(find.text('Log out'), findsNothing);
      await _openSettings(tester);
      expect(router.state.uri.path, AppRoutes.settings);
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(ProductListPage, skipOffstage: false), findsNothing);
      expect(find.byType(SettingsPage, skipOffstage: false), findsNothing);
      expect(router.routeInformationProvider.value.uri.path, AppRoutes.login);
      expect(router.canPop(), false);
      expect(repository.user, isNull);
      expect(repository.logoutCalls, 1);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ProductListPage), findsNothing);
    },
  );

  testWidgets(
    'unauthenticated navigation to protected paths always reaches login',
    (tester) async {
      await _showApp(tester, FakeAuthRepository());
      final router = _router(tester);
      for (final path in [
        AppRoutes.home,
        AppRoutes.settings,
        AppRoutes.showcase,
        '/unknown-protected-path',
      ]) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, AppRoutes.login);
        expect(find.byType(LoginPage), findsOneWidget);
        expect(router.canPop(), false);
      }
    },
  );

  for (final path in [AppRoutes.login, AppRoutes.splash]) {
    testWidgets('authenticated user opening $path goes home', (tester) async {
      await _showApp(
        tester,
        FakeAuthRepository(user: authTestUser),
        location: path,
      );
      final router = _router(tester);
      expect(find.byType(ProductListPage), findsOneWidget);
      router.go(path);
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
      expect(router.canPop(), false);
    });
  }

  testWidgets('settings deep link survives authenticated startup', (
    tester,
  ) async {
    await _showApp(
      tester,
      FakeAuthRepository(user: authTestUser),
      location: AppRoutes.settings,
    );
    expect(_router(tester).state.uri.path, AppRoutes.settings);
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      2,
    );
  });

  testWidgets('tabs retain grid mode and system Back returns Home', (
    tester,
  ) async {
    final products = FakeProductRepository(
      onGetProducts: () async => catalogPage([catalogProduct()]),
    );
    await _showApp(
      tester,
      FakeAuthRepository(user: authTestUser),
      products: products,
    );
    await tester.tap(find.byTooltip('Switch to grid view'));
    await tester.pumpAndSettle();
    final home = tester.element(find.byType(ProductListPage));
    final calls = products.productCalls;

    await tester.tap(find.widgetWithText(NavigationDestination, 'Favorite'));
    await tester.pumpAndSettle();
    expect(find.byType(FavoritesPage), findsOneWidget);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Setting'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(tester.element(find.byType(ProductListPage)), same(home));
    expect(find.byType(ProductGridItem), findsOneWidget);
    expect(products.productCalls, calls);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      0,
    );
  });

  testWidgets('product opened from Favorite returns to the Favorite tab', (
    tester,
  ) async {
    await _showApp(
      tester,
      FakeAuthRepository(user: authTestUser),
      favorites: FakeFavoritesRepository(products: [catalogProduct()]),
      products: FakeProductRepository(
        onGetProductById: (id) async => catalogProduct(id: id),
      ),
    );
    await tester.tap(find.widgetWithText(NavigationDestination, 'Favorite'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ProductCard));
    await tester.pumpAndSettle();
    expect(find.byType(ProductDetailPage), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(FavoritesPage), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      1,
    );
  });

  testWidgets(
    'session restoration survives app reconstruction; logout stays logged out',
    (tester) async {
      final repository = FakeAuthRepository();
      await _showApp(tester, repository);
      await _login(tester);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await _showApp(tester, repository);
      expect(find.byType(ProductListPage), findsOneWidget);
      expect(repository.restoreCalls, 2);
      expect(repository.loginCalls, 1);
      await _openSettings(tester);
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await _showApp(tester, repository);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(repository.restoreCalls, 3);
      expect(repository.loginCalls, 1);
    },
  );

  testWidgets('restoration failure resolves splash and shows a safe SnackBar', (
    tester,
  ) async {
    final repository = FakeAuthRepository()
      ..onRestore = () async => throw const UnknownFailure();
    await _showApp(tester, repository);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(SplashPage), findsNothing);
    expect(find.text(const UnknownFailure().message), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('logout failure keeps settings open and surfaces its error', (
    tester,
  ) async {
    final repository = FakeAuthRepository(user: authTestUser)
      ..onLogout = () async => throw const UnknownFailure();
    await _showApp(tester, repository);
    await _openSettings(tester);
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.text(const UnknownFailure().message), findsOneWidget);
    expect(repository.user, same(authTestUser));
    expect(_router(tester).canPop(), false);
    repository.onLogout = null;
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text(const UnknownFailure().message), findsNothing);
    expect(_router(tester).canPop(), false);
  });

  testWidgets('showcase push preserves home and back returns to it', (
    tester,
  ) async {
    await _showApp(tester, FakeAuthRepository(user: authTestUser));
    final router = _router(tester);
    await _openShowcase(tester);
    expect(find.byType(WidgetShowcasePage), findsOneWidget);
    expect(find.byType(ProductListPage, skipOffstage: false), findsOneWidget);
    expect(router.canPop(), true);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(ProductListPage), findsOneWidget);
    expect(router.canPop(), false);
  }, skip: !kDebugMode);

  testWidgets(
    'logout also removes a pushed protected showcase from history',
    (tester) async {
      await _showApp(tester, FakeAuthRepository(user: authTestUser));
      final router = _router(tester);
      await _openShowcase(tester);
      tester
          .element(find.byType(WidgetShowcasePage))
          .read<AuthBloc>()
          .add(const LogoutRequested());
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(ProductListPage, skipOffstage: false), findsNothing);
      expect(
        find.byType(WidgetShowcasePage, skipOffstage: false),
        findsNothing,
      );
      expect(router.canPop(), false);
    },
    skip: !kDebugMode,
  );

  testWidgets('authenticated unknown route shows ErrorView and recovers home', (
    tester,
  ) async {
    await _showApp(tester, FakeAuthRepository(user: authTestUser));
    _router(tester).go('/unknown-shop-6-path');
    await tester.pumpAndSettle();
    expect(find.byType(ErrorView), findsOneWidget);
    await tester.tap(find.text('Back to home'));
    await tester.pumpAndSettle();
    expect(find.byType(ProductListPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('nested product link works with go and system Back', (
    tester,
  ) async {
    final products = FakeProductRepository(
      onGetProductById: (id) async => catalogProduct(id: id),
    );
    await _showApp(
      tester,
      FakeAuthRepository(user: authTestUser),
      products: products,
    );
    final router = _router(tester);
    tester.element(find.byType(ProductListPage)).go('/product/1');
    await tester.pumpAndSettle();
    expect(find.byType(ProductDetailPage), findsOneWidget);
    expect(router.state.uri.path, '/product/1');
    expect(router.state.extra, isNull);
    expect(products.detailRequests, [1]);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ProductListPage), findsOneWidget);
    expect(router.state.uri.path, '/');
  });

  testWidgets('restored session opens a cold product link', (tester) async {
    final products = FakeProductRepository(
      onGetProductById: (id) async => catalogProduct(id: id),
    );
    await _showApp(
      tester,
      FakeAuthRepository(user: authTestUser),
      location: '/product/1',
      products: products,
    );
    expect(find.byType(ProductDetailPage), findsOneWidget);
    expect(products.detailRequests, [1]);
  });

  testWidgets('logged out product link redirects before fetching detail', (
    tester,
  ) async {
    final products = FakeProductRepository();
    await _showApp(
      tester,
      FakeAuthRepository(),
      location: '/product/1',
      products: products,
    );
    expect(find.byType(LoginPage), findsOneWidget);
    expect(_router(tester).state.uri.path, '/login');
    expect(products.detailRequests, isEmpty);
    await _login(tester);
    expect(find.byType(ProductListPage), findsOneWidget);
    expect(products.detailRequests, isEmpty);
  });

  testWidgets('invalid product id shows an error without a lookup', (
    tester,
  ) async {
    final products = FakeProductRepository();
    await _showApp(
      tester,
      FakeAuthRepository(user: authTestUser),
      products: products,
    );
    _router(tester).go('/product/abc');
    await tester.pumpAndSettle();
    expect(find.byType(ErrorView), findsOneWidget);
    expect(
      find.text(const InvalidProductLinkFailure().message),
      findsOneWidget,
    );
    expect(products.detailRequests, isEmpty);
  });

  testWidgets('missing product shows a 404 message without retry', (
    tester,
  ) async {
    final products = FakeProductRepository();
    await _showApp(
      tester,
      FakeAuthRepository(user: authTestUser),
      products: products,
    );
    _router(tester).go('/product/99999');
    await tester.pumpAndSettle();
    expect(find.text('Product not found'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    expect(products.detailRequests, [99999]);
  });

  testWidgets('tabs and detail Back preserve the filtered second page', (
    tester,
  ) async {
    final pages = FakeProductRepository(
      onGetPage: (skip) async => ProductPage(
        items: [
          for (var id = skip + 1; id <= skip + 20; id++)
            catalogProduct(id: id, title: 'Football $id'),
        ],
        total: 40,
        skip: skip,
        limit: 20,
      ),
      onGetProductById: (id) async => catalogProduct(id: id),
    );
    await _showApp(
      tester,
      FakeAuthRepository(user: authTestUser),
      products: pages,
    );
    final router = _router(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Sports'));
    await tester.pumpAndSettle();
    final search = find.byType(TextField);
    await tester.enterText(search, 'Football');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    final results = find.byType(CustomScrollView);
    final scrollable = find.descendant(
      of: results,
      matching: find.byType(Scrollable),
    );
    final card = find.byKey(const ValueKey(23));
    await tester.scrollUntilVisible(card, 550, scrollable: scrollable);
    await tester.pumpAndSettle();
    final controller = tester.widget<CustomScrollView>(results).controller!;
    final offset = controller.offset;
    final calls = pages.productCalls;
    expect(pages.requests.last.skip, 20);

    for (final label in ['Favorite', 'Setting', 'Home']) {
      await tester.tap(find.widgetWithText(NavigationDestination, label));
      await tester.pumpAndSettle();
    }
    expect(
      tester.widget<CustomScrollView>(results).controller,
      same(controller),
    );
    expect(controller.offset, offset);
    expect(pages.productCalls, calls);
    expect(tester.widget<TextField>(search).controller!.text, 'Football');

    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/product/23');
    expect(router.state.extra, isNull);
    expect(pages.detailRequests, [23]);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/');
    expect(tester.widget<TextField>(search).controller!.text, 'Football');
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Sports'))
          .selected,
      isTrue,
    );
    expect(
      tester.widget<CustomScrollView>(results).controller,
      same(controller),
    );
    expect(controller.offset, closeTo(offset, 0.01));
    expect(card.hitTestable(), findsOneWidget);
    expect(pages.productCalls, calls);
  });

  testWidgets('grid tile pushes its detail route', (tester) async {
    final pages = FakeProductRepository(
      onGetProducts: () async => catalogPage([catalogProduct()]),
      onGetProductById: (id) async => catalogProduct(id: id),
    );
    await _showApp(
      tester,
      FakeAuthRepository(user: authTestUser),
      products: pages,
    );
    await tester.tap(find.byIcon(Icons.grid_view));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ProductGridItem));
    await tester.pumpAndSettle();
    expect(find.byType(ProductDetailPage), findsOneWidget);
    expect(pages.detailRequests, [1]);
  });

  testWidgets(
    'list, grid and detail hearts stay in sync and keep their route',
    (tester) async {
      final first = catalogProduct();
      final second = catalogProduct(id: 2, title: 'Lamp');
      final products = FakeProductRepository(
        onGetProducts: () async => catalogPage([first, second]),
        onGetProductById: (_) async => first,
      );
      await _showApp(
        tester,
        FakeAuthRepository(user: authTestUser),
        products: products,
      );
      final router = _router(tester);

      Finder cardHeart(Type cardType, String title) => find.descendant(
        of: find.widgetWithText(cardType, title),
        matching: find.descendant(
          of: find.byType(FavoriteButton),
          matching: find.byType(IconButton),
        ),
      );

      final listHeart = cardHeart(ProductCard, first.title);
      final tappedHeart = tester.element(listHeart);
      final otherHeart = tester.element(cardHeart(ProductCard, second.title));
      expect(tester.widget<IconButton>(listHeart).tooltip, 'Add to favorites');

      final rebuilt = <Element>{};
      final previousRebuildCallback = debugOnRebuildDirtyWidget;
      debugOnRebuildDirtyWidget = (element, _) => rebuilt.add(element);
      try {
        await tester.tap(listHeart);
        await tester.pumpAndSettle();
      } finally {
        debugOnRebuildDirtyWidget = previousRebuildCallback;
      }
      expect(rebuilt, contains(tappedHeart));
      expect(rebuilt, isNot(contains(otherHeart)));
      expect(
        rebuilt.where((element) {
          final widget = element.widget;
          return widget is ProductCard || widget is SliverList;
        }),
        isEmpty,
      );
      expect(
        tester.widget<IconButton>(listHeart).tooltip,
        'Remove from favorites',
      );
      expect(router.state.uri.path, AppRoutes.home);
      expect(products.detailRequests, isEmpty);

      await tester.tap(find.byIcon(Icons.grid_view));
      await tester.pumpAndSettle();
      final gridHeart = cardHeart(ProductGridItem, first.title);
      expect(
        tester.widget<IconButton>(gridHeart).tooltip,
        'Remove from favorites',
      );
      await tester.tap(gridHeart);
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(gridHeart).tooltip, 'Add to favorites');
      expect(router.state.uri.path, AppRoutes.home);
      expect(products.detailRequests, isEmpty);

      await tester.tap(find.text(first.title));
      await tester.pumpAndSettle();
      expect(find.byType(ProductDetailPage), findsOneWidget);
      await tester.tap(find.byTooltip('Add to favorites'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Remove from favorites'), findsOneWidget);
      expect(router.state.uri.path, AppRoutes.productPath(first.id));
      expect(products.detailRequests, [first.id]);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(
        tester.widget<IconButton>(gridHeart).tooltip,
        'Remove from favorites',
      );
      await tester.tap(find.byIcon(Icons.view_list));
      await tester.pumpAndSettle();
      expect(
        tester.widget<IconButton>(listHeart).tooltip,
        'Remove from favorites',
      );
      expect(
        tester.widget<IconButton>(cardHeart(ProductCard, second.title)).tooltip,
        'Add to favorites',
      );
    },
  );

  testWidgets('favorites deep link requires an authenticated session', (
    tester,
  ) async {
    await _showApp(tester, FakeAuthRepository(), location: AppRoutes.favorites);
    expect(_router(tester).state.uri.path, AppRoutes.login);
    expect(find.byType(FavoritesPage), findsNothing);
  });

  testWidgets('favorites deep link survives authenticated startup', (
    tester,
  ) async {
    await _showApp(
      tester,
      FakeAuthRepository(user: authTestUser),
      location: AppRoutes.favorites,
    );
    expect(_router(tester).state.uri.path, AppRoutes.favorites);
    expect(find.text('You have no favorites yet.'), findsOneWidget);
  });

  testWidgets(
    'cart and favorites show restore errors instead of empty states',
    (tester) async {
      final cart = FakeCartRepository()
        ..onLoad = () async => throw const NetworkFailure();
      final favorites = FakeFavoritesRepository()
        ..onLoad = () async => throw const UnknownFailure();
      await _showApp(
        tester,
        FakeAuthRepository(user: authTestUser),
        location: AppRoutes.cart,
        cart: cart,
        favorites: favorites,
      );
      expect(find.text(const NetworkFailure().message), findsOneWidget);
      expect(find.text('Your cart is empty.'), findsNothing);
      cart.onLoad = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Your cart is empty.'), findsOneWidget);

      _router(tester).go(AppRoutes.favorites);
      await tester.pumpAndSettle();
      expect(find.text(const UnknownFailure().message), findsOneWidget);
      expect(find.text('You have no favorites yet.'), findsNothing);
      expect(find.text('Try again'), findsNothing);
      expect(find.byType(LoadingView), findsNothing);
    },
  );

  testWidgets('favorites show restored products offline and can be emptied', (
    tester,
  ) async {
    final pending = Completer<List<Product>>();
    final favorites = FakeFavoritesRepository()..onLoad = () => pending.future;
    final products = FakeProductRepository(
      onGetProducts: () async => throw const NetworkFailure(),
    );
    await _showApp(
      tester,
      FakeAuthRepository(user: authTestUser),
      products: products,
      favorites: favorites,
    );
    await tester.tap(find.widgetWithText(NavigationDestination, 'Favorite'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(FavoritesPage), findsOneWidget);
    expect(find.text('Loading favorites…'), findsOneWidget);

    final first = catalogProduct();
    final second = catalogProduct(id: 2, title: 'Lamp', price: 120000);
    pending.complete([first, second]);
    await tester.pumpAndSettle();
    final cards = find.byType(ProductCard);
    expect(tester.widgetList<ProductCard>(cards).map((card) => card.key), [
      ValueKey(first.id),
      ValueKey(second.id),
    ]);
    expect(find.text(first.title), findsOneWidget);
    expect(find.text(second.title), findsOneWidget);
    expect(find.text(first.category), findsNWidgets(2));
    expect(find.text('250.000 ₫'), findsOneWidget);
    expect(find.text('120.000 ₫'), findsOneWidget);

    final remove = find.byTooltip('Remove from favorites');
    await tester.tap(remove.first);
    await tester.pumpAndSettle();
    expect(find.text(first.title), findsNothing);
    expect(cards, findsOneWidget);
    expect(_router(tester).state.uri.path, AppRoutes.favorites);
    await tester.tap(remove);
    await tester.pumpAndSettle();
    expect(cards, findsNothing);
    expect(find.text('You have no favorites yet.'), findsOneWidget);
    await tester.tap(find.text('Browse products'));
    await tester.pumpAndSettle();
    expect(_router(tester).state.uri.path, AppRoutes.home);
    expect(find.byType(ProductListPage), findsOneWidget);
    expect(products.detailRequests, isEmpty);
  });

  testWidgets('cart deep link requires an authenticated session', (
    tester,
  ) async {
    final cart = FakeCartRepository();
    await _showApp(
      tester,
      FakeAuthRepository(),
      location: AppRoutes.cart,
      cart: cart,
    );

    final router = _router(tester);
    expect(router.state.uri.path, AppRoutes.login);
    expect(find.byType(CartPage), findsNothing);
    expect(router.canPop(), isFalse);
    expect(cart.loadCalls, 1);
  });

  testWidgets('cart deep link survives authenticated startup and can go back', (
    tester,
  ) async {
    await _showApp(
      tester,
      FakeAuthRepository(user: authTestUser),
      location: AppRoutes.cart,
    );

    final router = _router(tester);
    expect(router.state.uri.path, AppRoutes.cart);
    expect(find.byType(CartPage), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(ProductListPage), findsOneWidget);
    expect(router.state.uri.path, AppRoutes.home);
  });

  testWidgets('cart shows loading, then restored items and badge', (
    tester,
  ) async {
    final pending = Completer<List<CartItem>>();
    final cart = FakeCartRepository()..onLoad = () => pending.future;
    await _showApp(tester, FakeAuthRepository(user: authTestUser), cart: cart);

    await tester.tap(find.byTooltip('Open cart'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(CartPage), findsOneWidget);
    expect(find.text('Loading cart…'), findsOneWidget);
    expect(find.text('Your cart is empty.'), findsNothing);

    final item = CartItem.fromProduct(catalogProduct()).withQuantity(2);
    pending.complete([item]);
    await tester.pumpAndSettle();
    expect(find.byType(LoadingView), findsNothing);
    expect(find.text('Your cart is empty.'), findsNothing);
    expect(find.text(item.title), findsOneWidget);
    expect(find.text('2 items'), findsOneWidget);
    expect(find.text('Total 500.000 ₫'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byType(Badge), matching: find.text('2')),
      findsOneWidget,
    );
  });

  testWidgets('cart push pops to detail and Browse products goes to the list', (
    tester,
  ) async {
    final products = FakeProductRepository(
      onGetProductById: (id) async => catalogProduct(id: id),
    );
    await _showApp(
      tester,
      FakeAuthRepository(user: authTestUser),
      location: AppRoutes.productPath(1),
      products: products,
    );

    final router = _router(tester);
    unawaited(router.push<void>(AppRoutes.cart));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(ProductDetailPage), findsOneWidget);
    expect(router.state.uri.path, AppRoutes.productPath(1));
    expect(products.detailRequests, [1]);

    unawaited(router.push<void>(AppRoutes.cart));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Browse products'));
    await tester.pumpAndSettle();
    expect(find.byType(ProductListPage), findsOneWidget);
    expect(router.state.uri.path, AppRoutes.home);
  });

  testWidgets('the app shares a cart across routes and keeps it on logout', (
    tester,
  ) async {
    final repository = FakeCartRepository();
    await _showApp(
      tester,
      FakeAuthRepository(user: authTestUser),
      cart: repository,
    );
    final router = _router(tester);
    final cart = tester.element(find.byType(ProductListPage)).read<CartBloc>();
    cart.add(CartItemAdded(catalogProduct()));

    unawaited(router.push<void>(AppRoutes.cart));
    await tester.pumpAndSettle();
    expect(tester.element(find.byType(CartPage)).read<CartBloc>(), same(cart));
    expect(find.text('1 item'), findsOneWidget);
    await tester.tap(find.byTooltip('Increase quantity'));
    await tester.pumpAndSettle();
    expect(cart.state.totalQuantity, 2);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, AppRoutes.home);
    await _openSettings(tester);
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    await _login(tester);
    unawaited(router.push<void>(AppRoutes.cart));
    await tester.pumpAndSettle();
    expect(find.text('2 items'), findsOneWidget);
    expect(repository.items.single.quantity, 2);
    expect(repository.loadCalls, 1);
    expect(repository.saves, hasLength(2));
  });

  testWidgets('catalog and detail share the live badge and cart quantities', (
    tester,
  ) async {
    final product = catalogProduct(stock: 3);
    final products = FakeProductRepository(
      onGetProducts: () async => catalogPage([product]),
      onGetProductById: (_) async => product,
    );
    await _showApp(
      tester,
      FakeAuthRepository(user: authTestUser),
      products: products,
    );

    final badge = find.byType(Badge);
    Finder badgeCount(String count) =>
        find.descendant(of: badge, matching: find.text(count));
    expect(tester.widget<Badge>(badge).isLabelVisible, isFalse);
    await tester.tap(find.byType(ProductCard));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add to cart'));
    await tester.pumpAndSettle();
    expect(find.text('In cart (1)'), findsOneWidget);
    expect(badgeCount('1'), findsOneWidget);
    expect(find.text('Added to cart'), findsOneWidget);

    await tester.tap(find.text('In cart (1)'));
    await tester.pumpAndSettle();
    expect(find.text('In cart (2)'), findsOneWidget);
    expect(badgeCount('2'), findsOneWidget);
    expect(find.text('Added to cart'), findsOneWidget);
    await tester.tap(find.text('View cart'));
    await tester.pumpAndSettle();
    expect(find.byType(CartPage), findsOneWidget);
    expect(find.text('Total 500.000 ₫'), findsOneWidget);

    await tester.tap(find.byTooltip('Increase quantity'));
    await tester.pumpAndSettle();
    expect(find.text('Total 750.000 ₫'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    final cappedButton = find.widgetWithText(AppButton, 'In cart (3)');
    expect(tester.widget<AppButton>(cappedButton).onPressed, isNull);
    expect(badgeCount('3'), findsOneWidget);
    expect(find.text('Added to cart'), findsNothing);
    expect(products.detailRequests, [product.id]);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(badgeCount('3'), findsOneWidget);
    await tester.tap(find.byTooltip('Open cart'));
    await tester.pumpAndSettle();
    expect(find.byType(CartPage), findsOneWidget);
    await tester.tap(find.byTooltip('Remove item'));
    await tester.pumpAndSettle();
    expect(find.text('Browse products'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(tester.widget<Badge>(badge).isLabelVisible, isFalse);
    expect(products.productCalls, 1);
  });

  test('showcase route is registered only in debug mode', () {
    final notifier = ChangeNotifier();
    final router = createAppRouter(
      authStatus: () => RouteAuthStatus.authenticated,
      refreshListenable: notifier,
      homeBuilder: (context, state) => const SizedBox(),
      loginBuilder: (context, state) => const SizedBox(),
      cartBuilder: (context, state) => const SizedBox(),
      checkoutBuilder: (context, state) => const SizedBox(),
      orderSuccessBuilder: (context, state) => const SizedBox(),
      hasRecentOrder: () => false,
      favoritesBuilder: (context, state) => const SizedBox(),
      settingsBuilder: (context, state) => const SizedBox(),
      productDetailBuilder: (context, id) => const SizedBox(),
    );
    addTearDown(router.dispose);
    addTearDown(notifier.dispose);
    final paths = router.configuration.routes.whereType<GoRoute>().map(
      (route) => route.path,
    );
    expect(paths.contains(AppRoutes.showcase), kDebugMode);
    expect(paths.contains(AppRoutes.splash), true);
  });
}
