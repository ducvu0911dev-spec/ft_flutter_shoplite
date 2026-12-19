import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/theme/app_theme.dart';
import 'package:shoplite/core/widgets/empty_view.dart';
import 'package:shoplite/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:shoplite/features/cart/presentation/bloc/cart_event.dart';
import 'package:shoplite/features/cart/presentation/pages/cart_page.dart';
import 'package:shoplite/features/cart/presentation/widgets/cart_item_tile.dart';
import 'package:shoplite/features/products/presentation/widgets/product_thumbnail.dart';

import '../../../../support/fake_cart_repository.dart';
import '../../../../support/fake_product_repository.dart';

void main() {
  testWidgets('updates quantities, stock controls, line totals and summary', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final cart = CartBloc(repository: FakeCartRepository())
      ..add(const CartStarted())
      ..add(CartItemAdded(catalogProduct(price: 250000)))
      ..add(
        CartItemAdded(
          catalogProduct(id: 2, title: 'Tennis ball', price: 50000),
        ),
      );
    addTearDown(cart.close);
    await tester.pumpWidget(
      BlocProvider.value(
        value: cart,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const CartPage(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final football = find.byKey(const ValueKey(1));
    final tennisBall = find.byKey(const ValueKey(2));
    Finder button(Finder tile, String tooltip) => find.descendant(
      of: tile,
      matching: find.byWidgetPredicate(
        (widget) => widget is IconButton && widget.tooltip == tooltip,
      ),
    );
    final increase = button(football, 'Increase quantity');
    final decrease = button(football, 'Decrease quantity');
    final unchangedTile = tester.widget<CartItemTile>(tennisBall);

    expect(tester.widget(football), isA<CartItemTile>());
    expect(find.byType(ProductThumbnail), findsNWidgets(2));
    expect(find.text('250.000 ₫ each'), findsOneWidget);
    expect(find.text('2 items'), findsOneWidget);
    expect(find.text('Total 300.000 ₫'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Checkout'))
          .onPressed,
      isNotNull,
    );

    for (var i = 0; i < 2; i++) {
      await tester.tap(increase);
      await tester.pumpAndSettle();
    }
    expect(tester.widget<IconButton>(increase).onPressed, isNull);
    expect(find.text('750.000 ₫'), findsOneWidget);
    expect(find.text('Total 800.000 ₫'), findsOneWidget);
    expect(find.text('4 items'), findsOneWidget);
    expect(tester.widget<CartItemTile>(tennisBall), same(unchangedTile));

    await tester.tap(decrease);
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(increase).onPressed, isNotNull);
    expect(find.text('500.000 ₫'), findsOneWidget);
    expect(find.text('Total 550.000 ₫'), findsOneWidget);

    await tester.tap(button(tennisBall, 'Remove item'));
    await tester.pumpAndSettle();
    expect(tennisBall, findsNothing);
    expect(find.text('Total 500.000 ₫'), findsOneWidget);

    await tester.tap(decrease);
    await tester.pumpAndSettle();
    expect(find.text('1 item'), findsOneWidget);
    expect(find.text('Total 250.000 ₫'), findsOneWidget);
    await tester.tap(decrease);
    await tester.pumpAndSettle();
    expect(football, findsNothing);
    expect(find.byType(EmptyView), findsOneWidget);
    expect(find.text('Browse products'), findsOneWidget);
    expect(find.text('Checkout'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
