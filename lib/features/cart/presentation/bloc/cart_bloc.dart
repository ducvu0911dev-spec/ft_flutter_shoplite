import 'package:bloc/bloc.dart';

import '../../domain/entities/cart_item.dart';
import 'cart_event.dart';
import 'cart_state.dart';

class CartBloc extends Bloc<CartEvent, CartState> {
  CartBloc() : super(CartState()) {
    on<CartItemAdded>(_addItem);
    on<CartQuantityDecremented>(_decrementQuantity);
    on<CartItemRemoved>(_removeItem);
    on<CartCleared>((event, emit) {
      if (state.items.isNotEmpty) emit(CartState());
    });
  }

  void _addItem(CartItemAdded event, Emitter<CartState> emit) {
    final index = _indexOf(event.productId);
    final product = event.product;
    if (index == -1) {
      if (product == null || product.stock <= 0) return;
      emit(CartState(items: [...state.items, CartItem.fromProduct(product)]));
      return;
    }

    final item = state.items[index];
    final availableStock = product?.stock ?? item.stockLimit;
    if (item.quantity >= item.stockLimit || item.quantity >= availableStock) {
      return;
    }
    _setQuantity(index, item.quantity + 1, emit);
  }

  void _decrementQuantity(
    CartQuantityDecremented event,
    Emitter<CartState> emit,
  ) {
    final index = _indexOf(event.productId);
    if (index == -1) return;
    _setQuantity(index, state.items[index].quantity - 1, emit);
  }

  void _removeItem(CartItemRemoved event, Emitter<CartState> emit) {
    final index = _indexOf(event.productId);
    if (index == -1) return;
    _setQuantity(index, 0, emit);
  }

  int _indexOf(int productId) =>
      state.items.indexWhere((item) => item.productId == productId);

  void _setQuantity(int index, int quantity, Emitter<CartState> emit) {
    final items = [...state.items];
    if (quantity == 0) {
      items.removeAt(index);
    } else {
      items[index] = items[index].withQuantity(quantity);
    }
    emit(CartState(items: items));
  }
}
