import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/features/cart/domain/entities/cart_item.dart';
import 'package:shoplite/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:shoplite/features/cart/presentation/bloc/cart_event.dart';
import 'package:shoplite/features/cart/presentation/bloc/cart_state.dart';
import 'package:shoplite/features/products/domain/entities/product.dart';

import '../../../../support/fake_cart_repository.dart';

void main() {
  test('starts empty and adds the same product into one line', () async {
    final product = _product();
    final bloc = CartBloc(repository: FakeCartRepository());

    expect(bloc.state.status, CartStatus.loading);
    expect(bloc.state.items, isEmpty);
    expect(bloc.state.totalQuantity, 0);
    expect(bloc.state.grandTotal, 0);
    await _start(bloc);
    final states = bloc.stream.toList();
    bloc
      ..add(CartItemAdded(product))
      ..add(CartItemAdded(product));
    await bloc.close();

    final emitted = await states;
    expect(emitted.map((state) => state.totalQuantity), [1, 2]);
    final item = emitted.last.items.single;
    expect(item.productId, product.id);
    expect(item.title, product.title);
    expect(item.thumbnail, product.thumbnail);
    expect(item.unitPrice, 9.99);
    expect(item.quantity, 2);
    expect(item.stockLimit, product.stock);
    expect(emitted.first.items.single.quantity, 1);
  });

  test('decrements a line down to one and then removes it', () async {
    final product = _product();
    final states = await _runCart([
      CartItemAdded(product),
      CartItemAdded(product),
      const CartQuantityDecremented(1),
      const CartQuantityDecremented(1),
      const CartQuantityDecremented(1),
    ]);

    expect(states.map((state) => state.totalQuantity), [1, 2, 1, 0]);
    expect(states.map((state) => state.grandTotal), [9.99, 19.98, 9.99, 0]);
    expect(states.last.items, isEmpty);
  });

  test('ignores out-of-stock items and increments beyond the limit', () async {
    final lowStock = _product(stock: 2);
    final states = await _runCart([
      CartItemAdded(_product(id: 2, stock: 0)),
      const CartItemAdded.forProductId(1),
      CartItemAdded(lowStock),
      const CartItemAdded.forProductId(1),
      const CartItemAdded.forProductId(1),
      CartItemAdded(lowStock),
    ]);

    expect(states.map((state) => state.totalQuantity), [1, 2]);
    expect(states.last.items.single.productId, 1);
  });

  test(
    'a product supplied from detail must still have available stock',
    () async {
      final states = await _runCart([
        CartItemAdded(_product()),
        CartItemAdded(_product(stock: 1)),
      ]);

      expect(states.single.totalQuantity, 1);
    },
  );

  test('derives quantity and totals across multiple lines', () async {
    final product = _product();
    final states = await _runCart([
      CartItemAdded(product),
      CartItemAdded(product),
      CartItemAdded(product),
      CartItemAdded(_product(id: 2, price: 0.01)),
    ]);

    final cart = states.last;
    expect(cart.totalQuantity, 4);
    expect(cart.items.first.lineTotal, 29.97);
    expect(cart.items.first.lineTotal.toStringAsFixed(2), '29.97');
    expect(cart.grandTotal, 29.98);
  });

  test('removes a line by ID and clears the remaining cart', () async {
    final states = await _runCart([
      CartItemAdded(_product()),
      CartItemAdded(_product(id: 2)),
      const CartItemRemoved(3),
      const CartItemRemoved(1),
      const CartCleared(),
      const CartCleared(),
    ]);

    expect(states.map((state) => state.totalQuantity), [1, 2, 1, 0]);
    expect(states[2].items.single.productId, 2);
    expect(states.last.items, isEmpty);
  });

  test('state keeps an immutable snapshot of its items', () {
    final items = [CartItem.fromProduct(_product())];
    final state = CartState(items: items);

    items.clear();

    expect(state.items, hasLength(1));
    expect(state.items.clear, throwsUnsupportedError);
  });

  test(
    'queues an edit behind restore and saves the restored quantity',
    () async {
      final pendingLoad = Completer<List<CartItem>>();
      final loadStarted = Completer<void>();
      final repository = FakeCartRepository()
        ..onLoad = () {
          loadStarted.complete();
          return pendingLoad.future;
        };
      final bloc = CartBloc(repository: repository);
      addTearDown(bloc.close);
      final quantities = bloc.stream
          .take(2)
          .map((state) => state.totalQuantity);
      final emitted = quantities.toList();

      bloc
        ..add(const CartStarted())
        ..add(const CartItemAdded.forProductId(1));
      await loadStarted.future;
      expect(bloc.state.status, CartStatus.loading);
      expect(repository.saves, isEmpty);

      pendingLoad.complete([CartItem.fromProduct(_product())]);
      expect(await emitted, [1, 2]);
      expect(repository.loadCalls, 1);
      expect(repository.saves.single.single.quantity, 2);
    },
  );

  test(
    'a failed save keeps the previous cart and allows the next edit',
    () async {
      final original = CartItem.fromProduct(_product()).withQuantity(2);
      final firstSave = Completer<void>();
      final saveStarted = Completer<void>();
      final repository = FakeCartRepository(items: [original])
        ..onSave = (_) {
          saveStarted.complete();
          return firstSave.future;
        };
      final bloc = CartBloc(repository: repository);
      addTearDown(bloc.close);
      await _start(bloc);

      final originalState = bloc.state;
      final failure = bloc.stream.firstWhere((state) => state.failure != null);
      bloc.add(const CartItemRemoved(1));
      await saveStarted.future;
      expect(bloc.state, same(originalState));
      expect(repository.items.single, same(original));

      firstSave.completeError(StateError('failed write'));
      final failed = await failure;
      expect(failed.failure, const UnknownFailure());
      expect(failed.items, [original]);
      repository.onSave = null;
      final nextState = bloc.stream.firstWhere(
        (state) => state.totalQuantity == 1,
      );
      bloc.add(const CartQuantityDecremented(1));
      expect((await nextState).totalQuantity, 1);
      expect(repository.saves, hasLength(2));
      expect(repository.saves.first, isEmpty);
      expect(repository.items.single.quantity, 1);
    },
  );

  test('a failed restore protects the saved cart from edits', () async {
    final original = CartItem.fromProduct(_product());
    final repository = FakeCartRepository(items: [original])
      ..onLoad = () async => throw const NetworkFailure();
    final bloc = CartBloc(repository: repository);
    addTearDown(bloc.close);
    final failure = bloc.stream.firstWhere((state) => state.failure != null);
    bloc.add(const CartStarted());
    final failed = await failure;
    expect(failed.status, CartStatus.failure);
    expect(failed.failure, const NetworkFailure());

    bloc.add(CartItemAdded(_product()));
    repository.onLoad = null;
    final restored = await _start(bloc);
    expect(restored.items, [original]);
    expect(repository.saves, isEmpty);
  });
}

Future<List<CartState>> _runCart(List<CartEvent> events) async {
  final bloc = CartBloc(repository: FakeCartRepository());
  await _start(bloc);
  final states = bloc.stream.toList();
  for (final event in events) {
    bloc.add(event);
  }
  await bloc.close();
  return states;
}

Future<CartState> _start(CartBloc bloc) {
  final ready = bloc.stream.firstWhere(
    (state) => state.status == CartStatus.ready,
  );
  bloc.add(const CartStarted());
  return ready;
}

Product _product({int id = 1, int stock = 3, double price = 9.99}) => Product(
  id: id,
  title: 'Product $id',
  description: 'Description',
  category: 'Category',
  price: price,
  rating: 4,
  stock: stock,
  thumbnail: 'https://example.com/product-$id.png',
  imageUrls: const [],
);
