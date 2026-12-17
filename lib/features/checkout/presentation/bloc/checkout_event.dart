import '../../domain/entities/place_order_request.dart';

sealed class CheckoutEvent {
  const CheckoutEvent();
}

final class CheckoutStarted extends CheckoutEvent {
  const CheckoutStarted();
}

final class OrderPlaced extends CheckoutEvent {
  const OrderPlaced(this.request);

  final PlaceOrderRequest request;
}
