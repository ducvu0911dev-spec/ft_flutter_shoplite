import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/widgets/empty_view.dart';
import 'package:shoplite/features/favorites/presentation/bloc/favorites_bloc.dart';
import 'package:shoplite/features/products/presentation/pages/product_list_page.dart';
import 'package:shoplite/main.dart';

import 'support/fake_auth_repository.dart';
import 'support/fake_cart_repository.dart';
import 'support/fake_favorites_repository.dart';
import 'support/fake_product_repository.dart';

void main() {
  testWidgets('product list follows the device light and dark theme', (
    tester,
  ) async {
    final dispatcher = tester.binding.platformDispatcher;
    addTearDown(dispatcher.clearPlatformBrightnessTestValue);
    dispatcher.platformBrightnessTestValue = Brightness.light;

    final repository = FakeAuthRepository(user: authTestUser);
    final products = FakeProductRepository();
    final savedProduct = catalogProduct();
    final favorites = FakeFavoritesRepository(products: [savedProduct]);
    await tester.pumpWidget(
      ShopLiteApp(
        authRepository: repository,
        productRepository: products,
        cartRepository: FakeCartRepository(),
        favoritesRepository: favorites,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ShopLite'), findsOneWidget);
    expect(find.byType(ProductListPage), findsOneWidget);
    expect(find.byType(EmptyView), findsOneWidget);

    ThemeData currentTheme() => Theme.of(tester.element(find.byType(Scaffold)));

    expect(currentTheme().useMaterial3, isTrue);
    expect(currentTheme().brightness, Brightness.light);

    dispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();

    expect(currentTheme().useMaterial3, isTrue);
    expect(currentTheme().brightness, Brightness.dark);

    dispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();

    expect(currentTheme().brightness, Brightness.light);
    expect(repository.restoreCalls, 1);
    expect(products.productCalls, 1);
    expect(favorites.loadCalls, 1);
    final favoritesBloc = tester
        .element(find.byType(ProductListPage))
        .read<FavoritesBloc>();
    expect(favoritesBloc.state.items, [savedProduct]);
    expect(tester.takeException(), isNull);
  });
}
