import '../entities/order_confirmation.dart';
import '../entities/place_order_request.dart';

abstract interface class OrderRepository {
  Future<OrderConfirmation> placeOrder(PlaceOrderRequest request);
}
