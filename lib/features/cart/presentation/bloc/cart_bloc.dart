import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';

import '../../../../core/error/app_error_reporter.dart';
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
      if (state.status != CartStatus.ready) await _restore(emit);
      return;
    }
    final onCleared = event is CartCleared ? event.onComplete : null;
    if (state.status != CartStatus.ready) {
      onCleared?.call(false);
      return;
    }

    try {
      final items = switch (event) {
        CartItemAdded() => _addItem(event),
        CartQuantityDecremented(:final productId) => _decrement(productId),
        CartItemRemoved(:final productId) => _remove(productId),
        CartCleared() when state.items.isNotEmpty => const <CartItem>[],
        _ => null,
      };
      if (items != null) {
        if (state.failure != null) {
          emit(CartState(status: CartStatus.ready, items: state.items));
        }
        final updated = CartState(status: CartStatus.ready, items: items);
        await _repository.saveCart(updated.items);
        if (!emit.isDone) emit(updated);
      }
    } catch (error, stackTrace) {
      final failure = reportUnexpectedFailure(error, stackTrace);
      if (emit.isDone) return;
      emit(
        CartState(
          status: CartStatus.ready,
          items: state.items,
          failure: failure,
        ),
      );
      onCleared?.call(false);
      return;
    }
    if (!emit.isDone) onCleared?.call(true);
  }

  Future<void> _restore(Emitter<CartState> emit) async {
    if (state.status == CartStatus.failure) emit(CartState());
    try {
      final items = await _repository.loadCart();
      if (!emit.isDone) emit(CartState(status: CartStatus.ready, items: items));
    } catch (error, stackTrace) {
      final failure = reportUnexpectedFailure(error, stackTrace);
      if (!emit.isDone) {
        emit(CartState(status: CartStatus.failure, failure: failure));
      }
    }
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
