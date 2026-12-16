import '../../domain/entities/cart_item.dart';

final class CartItemDto {
  const CartItemDto._({
    required this.productId,
    required this.title,
    required this.thumbnail,
    required this.unitPriceInHundredths,
    required this.quantity,
    required this.stockLimit,
  });

  factory CartItemDto.fromEntity(CartItem item) => CartItemDto._(
    productId: item.productId,
    title: item.title,
    thumbnail: item.thumbnail,
    unitPriceInHundredths: item.unitPriceInHundredths,
    quantity: item.quantity,
    stockLimit: item.stockLimit,
  );

  factory CartItemDto.fromJson(Object? json) {
    if (json case {
      'productId': final int productId,
      'title': final String title,
      'thumbnail': final String thumbnail,
      'unitPriceInHundredths': final int unitPriceInHundredths,
      'quantity': final int quantity,
      'stockLimit': final int stockLimit,
    } when quantity > 0 && quantity <= stockLimit) {
      return CartItemDto._(
        productId: productId,
        title: title,
        thumbnail: thumbnail,
        unitPriceInHundredths: unitPriceInHundredths,
        quantity: quantity,
        stockLimit: stockLimit,
      );
    }
    throw const FormatException('Invalid cart item.');
  }

  final int productId;
  final String title;
  final String thumbnail;
  final int unitPriceInHundredths;
  final int quantity;
  final int stockLimit;

  CartItem toEntity() => CartItem(
    productId: productId,
    title: title,
    thumbnail: thumbnail,
    unitPriceInHundredths: unitPriceInHundredths,
    quantity: quantity,
    stockLimit: stockLimit,
  );

  Map<String, Object> toJson() => {
    'productId': productId,
    'title': title,
    'thumbnail': thumbnail,
    'unitPriceInHundredths': unitPriceInHundredths,
    'quantity': quantity,
    'stockLimit': stockLimit,
  };
}
