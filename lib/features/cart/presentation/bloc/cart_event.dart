import '../../../products/domain/entities/product.dart';

sealed class CartEvent {
  const CartEvent();
}

final class CartStarted extends CartEvent {
  const CartStarted();
}

final class CartItemAdded extends CartEvent {
  CartItemAdded(Product this.product) : productId = product.id;

  /// Adds one unit to an item already in the cart.
  const CartItemAdded.forProductId(this.productId) : product = null;

  final Product? product;
  final int productId;
}

final class CartQuantityDecremented extends CartEvent {
  const CartQuantityDecremented(this.productId);

  final int productId;
}

final class CartItemRemoved extends CartEvent {
  const CartItemRemoved(this.productId);

  final int productId;
}

final class CartCleared extends CartEvent {
  const CartCleared({this.onComplete});

  /// Reports whether the cart is empty and saved.
  final void Function(bool cleared)? onComplete;
}
