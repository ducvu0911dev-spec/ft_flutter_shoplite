import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/features/cart/domain/entities/cart_item.dart';
import 'package:shoplite/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:shoplite/features/cart/presentation/bloc/cart_event.dart';
import 'package:shoplite/features/cart/presentation/bloc/cart_state.dart';
import 'package:shoplite/features/products/domain/entities/product.dart';

void main() {
  test('starts empty and adds the same product into one line', () async {
    final product = _product();
    final bloc = CartBloc();
    final states = bloc.stream.toList();

    expect(bloc.state.items, isEmpty);
    expect(bloc.state.totalQuantity, 0);
    expect(bloc.state.grandTotal, 0);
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
}

Future<List<CartState>> _runCart(List<CartEvent> events) async {
  final bloc = CartBloc();
  final states = bloc.stream.toList();
  for (final event in events) {
    bloc.add(event);
  }
  await bloc.close();
  return states;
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
