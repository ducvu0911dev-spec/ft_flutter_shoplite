import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:shoplite/features/cart/data/datasources/cart_local_data_source.dart';
import 'package:shoplite/features/cart/data/repositories/cart_repository_impl.dart';
import 'package:shoplite/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:shoplite/features/cart/presentation/bloc/cart_event.dart';
import 'package:shoplite/features/cart/presentation/bloc/cart_state.dart';

import '../../../../../test/support/fake_product_repository.dart';

void main() {
  late Box<String> box;
  late CartBloc cart;

  Future<void> openCart() async {
    box = await Hive.openBox<String>(CartLocalDataSource.boxName);
    final repository = CartRepositoryImpl(CartLocalDataSource(box));
    cart = CartBloc(repository: repository);
    final ready = cart.stream.first;
    cart.add(const CartStarted());
    expect((await ready).status, CartStatus.ready);
  }

  Future<void> restartCart() async {
    await cart.close();
    await box.close();
    await openCart();
  }

  Future<void> editAndRestart(CartEvent event) async {
    final changed = cart.stream.first;
    cart.add(event);
    final updated = await changed;
    await restartCart();
    expect(cart.state.totalQuantity, updated.totalQuantity);
    expect(cart.state.grandTotal, updated.grandTotal);
  }

  setUp(() async {
    final directory = await Directory.systemTemp.createTemp('shoplite_cart_');
    addTearDown(() async {
      await Hive.close();
      await directory.delete(recursive: true);
    });
    Hive.init(directory.path);
    await openCart();
    addTearDown(() => cart.close());
  });

  test('each cart mutation persists through reopening storage', () async {
    final bag = catalogProduct(id: 1, price: 250000);
    final lamp = catalogProduct(id: 2, price: 50000);

    await editAndRestart(CartItemAdded(bag));
    expect(cart.state.items.single.productId, bag.id);
    expect(cart.state.totalQuantity, 1);
    expect(cart.state.grandTotal, 250000);

    await editAndRestart(CartItemAdded(lamp));
    expect(cart.state.items.map((item) => item.productId), [bag.id, lamp.id]);

    await editAndRestart(CartItemAdded.forProductId(bag.id));
    expect(cart.state.itemForProduct(bag.id)?.quantity, 2);
    expect(cart.state.grandTotal, 550000);

    await editAndRestart(CartQuantityDecremented(bag.id));
    expect(cart.state.itemForProduct(bag.id)?.quantity, 1);

    await editAndRestart(CartItemRemoved(bag.id));
    expect(cart.state.items.single.productId, lamp.id);

    await editAndRestart(const CartCleared());
    expect(cart.state.items, isEmpty);
  });

  test('ten queued increments restore the final visible quantity', () async {
    final product = catalogProduct(stock: 20);
    await editAndRestart(CartItemAdded(product));
    final quantities = cart.stream
        .map((state) => state.totalQuantity)
        .take(10)
        .toList();
    for (var tap = 0; tap < 10; tap++) {
      cart.add(CartItemAdded.forProductId(product.id));
    }
    expect(await quantities, [2, 3, 4, 5, 6, 7, 8, 9, 10, 11]);
    final visibleQuantity = cart.state.totalQuantity;

    await restartCart();
    expect(cart.state.totalQuantity, visibleQuantity);
  });
}
