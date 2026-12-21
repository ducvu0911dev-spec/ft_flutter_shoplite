import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/features/products/data/models/product_dto.dart';

import '../../../../support/shop20_catalog_fixture.dart';

void main() {
  test('maps a full JSON payload to every product entity field', () {
    // Arrange.
    final json = shop20ProductJson();

    // Act.
    final product = ProductDto.fromJson(json).toEntity();

    // Assert.
    expect(product.id, 7001);
    expect(product.title, 'Desk lamp');
    expect(product.description, 'Adjustable desk lamp');
    expect(product.category, 'home-decoration');
    expect(product.price, 250000);
    expect(product.rating, 4.5);
    expect(product.stock, 12);
    expect(product.thumbnail, 'https://example.invalid/lamp.jpg');
    expect(product.imageUrls, ['https://example.invalid/lamp.jpg']);
    expect(product.brand, 'Demo Home');
  });

  test('defaults an omitted optional brand to null', () {
    // Arrange.
    final json = shop20ProductJson()..remove('brand');

    // Act.
    final product = ProductDto.fromJson(json).toEntity();

    // Assert.
    expect(product.brand, isNull);
    expect(product.title, 'Desk lamp');
  });

  test('rejects a negative price instead of constructing a product', () {
    // Arrange.
    final json = shop20ProductJson()..['price_minor'] = -1;

    // Act and assert.
    expect(() => ProductDto.fromJson(json).toEntity(), throwsFormatException);
  });
}
