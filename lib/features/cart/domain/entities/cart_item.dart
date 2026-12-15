import '../../../products/domain/entities/product.dart';

final class CartItem {
  const CartItem({
    required this.productId,
    required this.title,
    required this.thumbnail,
    required this.unitPriceInHundredths,
    required this.quantity,
    required this.stockLimit,
  });

  factory CartItem.fromProduct(Product product) => CartItem(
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
  final int unitPriceInHundredths;
  final int quantity;
  final int stockLimit;

  double get unitPrice => unitPriceInHundredths / 100;
  int get lineTotalInHundredths => unitPriceInHundredths * quantity;
  double get lineTotal => lineTotalInHundredths / 100;

  CartItem withQuantity(int quantity) => CartItem(
    productId: productId,
    title: title,
    thumbnail: thumbnail,
    unitPriceInHundredths: unitPriceInHundredths,
    quantity: quantity,
    stockLimit: stockLimit,
  );
}
