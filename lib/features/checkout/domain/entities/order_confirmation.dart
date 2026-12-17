final class OrderConfirmation {
  const OrderConfirmation({
    required this.orderId,
    required this.itemCount,
    required this.totalInHundredths,
    required this.shippingName,
  });

  final int orderId;
  final int itemCount;
  final int totalInHundredths;
  final String shippingName;

  double get total => totalInHundredths / 100;
}
