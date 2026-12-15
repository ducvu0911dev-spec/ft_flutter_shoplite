import '../../../products/domain/entities/product.dart';

final class CartItem {
  const CartItem._({
    required this.productId,
    required this.title,
    required this.thumbnail,
    required int unitPriceInHundredths,
    required this.quantity,
    required this.stockLimit,
  }) : _unitPriceInHundredths = unitPriceInHundredths;

  factory CartItem.fromProduct(Product product) => CartItem._(
    productId: product.id,
    title: product.title,
    thumbnail: product.thumbnail,
    // Round once so quantity and total calculations use integer arithmetic.
    unitPriceInHundredths: (product.price * 100).round(),
    quantity: 1,
    stockLimit: product.stock,
  );

  final int productId;
  final String title;
  final String thumbnail;
  final int _unitPriceInHundredths;
  final int quantity;
  final int stockLimit;

  double get unitPrice => _unitPriceInHundredths / 100;
  int get lineTotalInHundredths => _unitPriceInHundredths * quantity;
  double get lineTotal => lineTotalInHundredths / 100;

  CartItem withQuantity(int quantity) => CartItem._(
    productId: productId,
    title: title,
    thumbnail: thumbnail,
    unitPriceInHundredths: _unitPriceInHundredths,
    quantity: quantity,
    stockLimit: stockLimit,
  );
}
