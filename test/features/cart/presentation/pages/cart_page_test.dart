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

import '../../../../support/fake_product_repository.dart';

void main() {
  testWidgets('updates quantities, stock controls, line totals and summary', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final cart = CartBloc()
      ..add(CartItemAdded(catalogProduct(price: 9.99)))
      ..add(
        CartItemAdded(catalogProduct(id: 2, title: 'Tennis ball', price: 5)),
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

    expect(tester.widget(football), isA<CartItemTile>());
    expect(find.byType(ProductThumbnail), findsNWidgets(2));
    expect(find.text('9.99 ₫ each'), findsOneWidget);
    expect(find.text('2 items'), findsOneWidget);
    expect(find.text('Total 14.99 ₫'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Checkout'))
          .onPressed,
      isNull,
    );

    for (var i = 0; i < 2; i++) {
      await tester.tap(increase);
      await tester.pumpAndSettle();
    }
    expect(tester.widget<IconButton>(increase).onPressed, isNull);
    expect(find.text('29.97 ₫'), findsOneWidget);
    expect(find.text('Total 34.97 ₫'), findsOneWidget);
    expect(find.text('4 items'), findsOneWidget);

    await tester.tap(decrease);
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(increase).onPressed, isNotNull);
    expect(find.text('19.98 ₫'), findsOneWidget);
    expect(find.text('Total 24.98 ₫'), findsOneWidget);

    await tester.tap(button(tennisBall, 'Remove item'));
    await tester.pumpAndSettle();
    expect(tennisBall, findsNothing);
    expect(find.text('Total 19.98 ₫'), findsOneWidget);

    await tester.tap(decrease);
    await tester.pumpAndSettle();
    expect(find.text('1 item'), findsOneWidget);
    expect(find.text('Total 9.99 ₫'), findsOneWidget);
    await tester.tap(decrease);
    await tester.pumpAndSettle();
    expect(football, findsNothing);
    expect(find.byType(EmptyView), findsOneWidget);
    expect(find.text('Browse products'), findsOneWidget);
    expect(find.text('Checkout'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
