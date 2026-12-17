import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter/foundation.dart';

import '../../domain/entities/cart_item.dart';
import '../../domain/repositories/cart_repository.dart';
import 'cart_event.dart';
import 'cart_state.dart';

class CartBloc extends Bloc<CartEvent, CartState> {
  CartBloc({required CartRepository repository})
    : _repository = repository,
      super(CartState()) {
    on<CartEvent>(_onEvent, transformer: sequential());
  }

  final CartRepository _repository;

  Future<void> _onEvent(CartEvent event, Emitter<CartState> emit) async {
    if (event is CartStarted) {
      if (state.status == CartStatus.loading) await _restore(emit);
      return;
    }
    final onCleared = event is CartCleared ? event.onComplete : null;
    if (state.status != CartStatus.ready) {
      onCleared?.call(false);
      return;
    }

    final items = switch (event) {
      CartItemAdded() => _addItem(event),
      CartQuantityDecremented(:final productId) => _decrement(productId),
      CartItemRemoved(:final productId) => _remove(productId),
      CartCleared() when state.items.isNotEmpty => const <CartItem>[],
      _ => null,
    };
    if (items == null) {
      onCleared?.call(true);
      return;
    }

    final updated = CartState(status: CartStatus.ready, items: items);
    try {
      await _repository.saveCart(updated.items);
    } catch (error) {
      if (kDebugMode) debugPrint('Cart save failed (${error.runtimeType}).');
      onCleared?.call(false);
      return;
    }
    emit(updated);
    onCleared?.call(true);
  }

  Future<void> _restore(Emitter<CartState> emit) async {
    List<CartItem> items = const [];
    try {
      items = await _repository.loadCart();
    } catch (error) {
      if (kDebugMode) debugPrint('Cart restore failed (${error.runtimeType}).');
    }
    emit(CartState(status: CartStatus.ready, items: items));
  }

  List<CartItem>? _addItem(CartItemAdded event) {
    final index = _indexOf(event.productId);
    final product = event.product;
    if (index == -1) {
      if (product == null || product.stock <= 0) return null;
      return [...state.items, CartItem.fromProduct(product)];
    }

    final item = state.items[index];
    final availableStock = product?.stock ?? item.stockLimit;
    if (item.quantity >= item.stockLimit || item.quantity >= availableStock) {
      return null;
    }
    return _withQuantity(index, item.quantity + 1);
  }

  List<CartItem>? _decrement(int productId) {
    final index = _indexOf(productId);
    return index == -1
        ? null
        : _withQuantity(index, state.items[index].quantity - 1);
  }

  List<CartItem>? _remove(int productId) {
    final index = _indexOf(productId);
    return index == -1 ? null : _withQuantity(index, 0);
  }

  int _indexOf(int productId) =>
      state.items.indexWhere((item) => item.productId == productId);

  List<CartItem> _withQuantity(int index, int quantity) {
    final items = [...state.items];
    if (quantity == 0) {
      items.removeAt(index);
    } else {
      items[index] = items[index].withQuantity(quantity);
    }
    return items;
  }
}
