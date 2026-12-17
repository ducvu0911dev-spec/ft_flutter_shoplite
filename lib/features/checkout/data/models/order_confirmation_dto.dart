import '../../domain/entities/order_confirmation.dart';
import '../../domain/entities/place_order_request.dart';

final class OrderConfirmationDto {
  const OrderConfirmationDto._(this.id);

  factory OrderConfirmationDto.fromJson(Object? json) {
    if (json case {'id': final int id} when id > 0) {
      return OrderConfirmationDto._(id);
    }
    throw const FormatException('Invalid order ID.');
  }

  final int id;

  OrderConfirmation toEntity(PlaceOrderRequest request) => OrderConfirmation(
    orderId: id,
    itemCount: request.itemCount,
    totalInHundredths: request.totalInHundredths,
    shippingName: request.shipping.fullName,
  );
}
