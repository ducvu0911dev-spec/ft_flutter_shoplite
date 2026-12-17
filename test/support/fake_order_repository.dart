import 'package:shoplite/features/checkout/domain/entities/order_confirmation.dart';
import 'package:shoplite/features/checkout/domain/entities/place_order_request.dart';
import 'package:shoplite/features/checkout/domain/repositories/order_repository.dart';

final class FakeOrderRepository implements OrderRepository {
  FakeOrderRepository({this.onPlaceOrder});

  final Future<OrderConfirmation> Function(PlaceOrderRequest)? onPlaceOrder;
  final requests = <PlaceOrderRequest>[];

  @override
  Future<OrderConfirmation> placeOrder(PlaceOrderRequest request) async {
    requests.add(request);
    return onPlaceOrder?.call(request) ??
        OrderConfirmation(
          orderId: 91,
          itemCount: request.itemCount,
          totalInHundredths: request.totalInHundredths,
          shippingName: request.shipping.fullName,
        );
  }
}
