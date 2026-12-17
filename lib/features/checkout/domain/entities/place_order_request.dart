import 'shipping_details.dart';

final class PlaceOrderRequest {
  PlaceOrderRequest({
    required this.userId,
    required List<OrderItem> items,
    required this.shipping,
    required this.totalInHundredths,
  }) : items = List.unmodifiable(items);

  final int userId;
  final List<OrderItem> items;
  final ShippingDetails shipping;

  /// The cart total at the time the order was placed.
  final int totalInHundredths;

  int get itemCount => items.fold(0, (total, item) => total + item.quantity);
}

final class OrderItem {
  const OrderItem({required this.productId, required this.quantity});

  final int productId;
  final int quantity;
}
