import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/features/cart/data/models/cart_item_dto.dart';
import 'package:shoplite/features/cart/domain/entities/cart_item.dart';

void main() {
  test('round trips a cart item through JSON with its exact unit price', () {
    const item = CartItem(
      productId: 17,
      title: 'Túi đựng đồ',
      thumbnail: 'https://example.com/bag.png',
      unitPriceInHundredths: 152499,
      quantity: 3,
      stockLimit: 8,
    );

    final json = jsonEncode(CartItemDto.fromEntity(item).toJson());
    final restored = CartItemDto.fromJson(jsonDecode(json)).toEntity();

    expect(restored.productId, item.productId);
    expect(restored.title, item.title);
    expect(restored.thumbnail, item.thumbnail);
    expect(restored.unitPriceInHundredths, item.unitPriceInHundredths);
    expect(restored.quantity, item.quantity);
    expect(restored.stockLimit, item.stockLimit);
    expect(restored.lineTotalInHundredths, item.lineTotalInHundredths);
  });
}
