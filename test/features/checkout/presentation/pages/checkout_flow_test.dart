import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/core/router/app_routes.dart';
import 'package:shoplite/core/widgets/app_button.dart';
import 'package:shoplite/core/widgets/empty_view.dart';
import 'package:shoplite/features/auth/presentation/pages/login_page.dart';
import 'package:shoplite/features/cart/domain/entities/cart_item.dart';
import 'package:shoplite/features/cart/presentation/pages/cart_page.dart';
import 'package:shoplite/features/checkout/domain/entities/order_confirmation.dart';
import 'package:shoplite/features/checkout/presentation/pages/checkout_page.dart';
import 'package:shoplite/features/checkout/presentation/pages/order_success_page.dart';
import 'package:shoplite/features/products/presentation/pages/product_list_page.dart';
import 'package:shoplite/features/settings/domain/entities/app_theme_mode.dart';
import 'package:shoplite/main.dart';

import '../../../../support/fake_auth_repository.dart';
import '../../../../support/fake_cart_repository.dart';
import '../../../../support/fake_favorites_repository.dart';
import '../../../../support/fake_order_repository.dart';
import '../../../../support/fake_product_repository.dart';
import '../../../../support/fake_settings_repository.dart';

const _item = CartItem(
  productId: 7001,
  title: 'Football',
  thumbnail: '',
  unitPriceInHundredths: 999,
  quantity: 3,
  stockLimit: 4,
);

Finder _field(String label) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == label,
);

Finder _placeOrder() => find.widgetWithText(AppButton, 'Place order');

GoRouter _router(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Scaffold).last));

Future<void> _mount(
  WidgetTester tester, {
  required String location,
  required FakeOrderRepository orders,
  required FakeCartRepository cart,
  bool signedIn = true,
}) async {
  await tester.pumpWidget(
    ShopLiteApp(
      authRepository: FakeAuthRepository(user: signedIn ? authTestUser : null),
      productRepository: FakeProductRepository(),
      cartRepository: cart,
      orderRepository: orders,
      favoritesRepository: FakeFavoritesRepository(),
      settingsRepository: FakeSettingsRepository(),
      initialThemeMode: AppThemeMode.system,
      initialLocation: location,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _fillShipping(WidgetTester tester) async {
  await tester.enterText(_field('Full name'), ' Alex Nguyen ');
  await tester.enterText(_field('Phone'), '0123456789');
  await tester.enterText(_field('Address'), '100 Example Street');
  await tester.enterText(_field('City'), 'Example City');
}

Future<void> _showSubmit(WidgetTester tester) async {
  await tester.ensureVisible(_placeOrder());
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('checkout deep link is guarded and empty carts can browse', (
    tester,
  ) async {
    final orders = FakeOrderRepository();
    final cart = FakeCartRepository();
    await _mount(
      tester,
      location: AppRoutes.checkout,
      orders: orders,
      cart: cart,
      signedIn: false,
    );
    expect(find.byType(LoginPage), findsOneWidget);
    expect(_router(tester).routeInformationProvider.value.uri.path, '/login');

    await tester.pumpWidget(const SizedBox.shrink());
    await _mount(
      tester,
      location: AppRoutes.checkout,
      orders: orders,
      cart: cart,
    );
    expect(find.byType(CheckoutPage), findsOneWidget);
    expect(find.byType(EmptyView), findsOneWidget);
    expect(_placeOrder(), findsNothing);
    await tester.tap(find.text('Browse products'));
    await tester.pumpAndSettle();
    expect(find.byType(ProductListPage), findsOneWidget);
    expect(orders.requests, isEmpty);
  });

  testWidgets('validates every field and advances focus with Next', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final orders = FakeOrderRepository();
    await _mount(
      tester,
      location: AppRoutes.checkout,
      orders: orders,
      cart: FakeCartRepository(items: [_item]),
    );
    await _showSubmit(tester);
    await tester.tap(_placeOrder());
    await tester.pumpAndSettle();
    expect(find.text('Required'), findsNWidgets(4));
    expect(orders.requests, isEmpty);

    await tester.ensureVisible(_field('Full name'));
    await tester.showKeyboard(_field('Full name'));
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(tester.widget<TextField>(_field('Phone')).focusNode!.hasFocus, true);
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(
      tester.widget<TextField>(_field('Address')).focusNode!.hasFocus,
      true,
    );
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(tester.widget<TextField>(_field('City')).focusNode!.hasFocus, true);

    await _fillShipping(tester);
    for (final invalid in ['01234', '0123456789012345', '01234x6789']) {
      await tester.enterText(_field('Phone'), invalid);
      await _showSubmit(tester);
      await tester.tap(_placeOrder());
      await tester.pumpAndSettle();
      expect(find.text('Enter 8–15 digits.'), findsOneWidget);
    }
    expect(orders.requests, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('retry preserves shipping, saves the clear, then shows success', (
    tester,
  ) async {
    final firstOrder = Completer<OrderConfirmation>();
    final retriedOrder = Completer<OrderConfirmation>();
    final cartSave = Completer<void>();
    var attempts = 0;
    final orders = FakeOrderRepository(
      onPlaceOrder: (_) =>
          ++attempts == 1 ? firstOrder.future : retriedOrder.future,
    );
    final cart = FakeCartRepository(items: [_item])
      ..onSave = (_) => cartSave.future;
    await _mount(tester, location: AppRoutes.cart, orders: orders, cart: cart);
    expect(find.byType(CartPage), findsOneWidget);
    expect(find.text('Total 29,97 ₫'), findsOneWidget);
    await tester.tap(find.text('Checkout'));
    await tester.pumpAndSettle();
    final router = _router(tester);
    expect(router.routeInformationProvider.value.uri.path, '/checkout');
    expect(find.text('Football × 3'), findsOneWidget);
    expect(find.text('29,97 ₫'), findsNWidgets(2));
    expect(find.text('Cash on delivery'), findsOneWidget);

    await _fillShipping(tester);
    await _showSubmit(tester);
    await tester.tap(_placeOrder());
    await tester.tap(_placeOrder());
    await tester.pump();
    expect(tester.widget<AppButton>(_placeOrder()).isLoading, true);
    expect(orders.requests, hasLength(1));
    expect(orders.requests.single.userId, authTestUser.id);
    expect(orders.requests.single.totalInHundredths, 2997);
    firstOrder.completeError(const NetworkFailure());
    await tester.pumpAndSettle();
    expect(find.text(const NetworkFailure().message), findsOneWidget);
    final retry = find.widgetWithText(AppButton, 'Retry');
    expect(tester.widget<AppButton>(retry).isLoading, false);
    expect(
      tester.widget<TextField>(_field('Full name')).controller!.text,
      ' Alex Nguyen ',
    );
    expect(
      tester.widget<TextField>(_field('Phone')).controller!.text,
      '0123456789',
    );
    expect(
      tester.widget<TextField>(_field('Address')).controller!.text,
      '100 Example Street',
    );
    expect(
      tester.widget<TextField>(_field('City')).controller!.text,
      'Example City',
    );
    expect(cart.items, [_item]);
    expect(cart.saves, isEmpty);

    await tester.tap(retry);
    await tester.pump();
    expect(orders.requests, hasLength(2));
    final request = orders.requests.last;
    expect(request.shipping.fullName, 'Alex Nguyen');
    retriedOrder.complete(
      OrderConfirmation(
        orderId: 812,
        itemCount: request.itemCount,
        totalInHundredths: request.totalInHundredths,
        shippingName: request.shipping.fullName,
      ),
    );
    await tester.pump();
    expect(cart.saves.single, isEmpty);
    expect(cart.items, [_item]);
    expect(find.byType(OrderSuccessPage), findsNothing);

    cartSave.complete();
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/order-success');
    expect(find.byType(OrderSuccessPage), findsOneWidget);
    expect(find.text('Order #812'), findsOneWidget);
    expect(find.text('3 items'), findsOneWidget);
    expect(find.text('Total 29,97 ₫'), findsOneWidget);
    expect(find.text('Shipping to Alex Nguyen'), findsOneWidget);
    expect(find.text('Continue shopping'), findsOneWidget);
    expect(cart.items, isEmpty);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/');
    expect(find.byType(ProductListPage), findsOneWidget);
    expect(router.canPop(), false);

    await tester.pumpWidget(const SizedBox.shrink());
    await _mount(
      tester,
      location: AppRoutes.orderSuccess,
      orders: orders,
      cart: cart,
    );
    expect(_router(tester).routeInformationProvider.value.uri.path, '/');
    expect(find.byType(OrderSuccessPage), findsNothing);
    expect(find.byType(ProductListPage), findsOneWidget);
    await tester.tap(find.byTooltip('Open cart'));
    await tester.pumpAndSettle();
    expect(find.text('Your cart is empty.'), findsOneWidget);
  });

  for (final failure in [
    const TimeoutFailure(),
    const ServerFailure(503),
    const ParseFailure(),
  ]) {
    testWidgets('checkout shows safe recovery for ${failure.runtimeType}', (
      tester,
    ) async {
      var attempts = 0;
      final orders = FakeOrderRepository(
        onPlaceOrder: (request) async {
          if (++attempts == 1) throw failure;
          return OrderConfirmation(
            orderId: 812,
            itemCount: request.itemCount,
            totalInHundredths: request.totalInHundredths,
            shippingName: request.shipping.fullName,
          );
        },
      );
      final cart = FakeCartRepository(items: [_item]);
      await _mount(
        tester,
        location: AppRoutes.checkout,
        orders: orders,
        cart: cart,
      );
      await _fillShipping(tester);
      await _showSubmit(tester);
      await tester.tap(_placeOrder());
      await tester.pumpAndSettle();

      expect(find.text(failure.message), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(cart.items, [_item]);
      expect(cart.saves, isEmpty);
      final retry = find.widgetWithText(AppButton, 'Retry');
      if (failure.isRecoverable) {
        await tester.tap(retry);
        await tester.pumpAndSettle();
        expect(orders.requests, hasLength(2));
        expect(find.byType(OrderSuccessPage), findsOneWidget);
      } else {
        expect(retry, findsNothing);
        expect(tester.widget<AppButton>(_placeOrder()).onPressed, isNull);
        expect(orders.requests, hasLength(1));
      }
    });
  }

  testWidgets('a cart save failure can be retried without a second order', (
    tester,
  ) async {
    final orders = FakeOrderRepository();
    final cart = FakeCartRepository(items: [_item])
      ..onSave = (_) async => throw StateError('storage unavailable');
    await _mount(
      tester,
      location: AppRoutes.checkout,
      orders: orders,
      cart: cart,
    );
    await _fillShipping(tester);
    await _showSubmit(tester);
    await tester.tap(_placeOrder());
    await tester.pumpAndSettle();
    expect(find.text('Order placed. The cart could not be cleared.'), findsOne);
    expect(cart.items, [_item]);
    final retry = find.widgetWithText(AppButton, 'Retry clearing cart');
    expect(retry, findsOneWidget);
    cart.onSave = null;
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(find.byType(OrderSuccessPage), findsOneWidget);
    expect(orders.requests, hasLength(1));
    expect(cart.items, isEmpty);
  });
}
