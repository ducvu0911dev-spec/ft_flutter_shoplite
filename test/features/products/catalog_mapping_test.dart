import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/core/network/base_remote_data_source.dart';
import 'package:shoplite/features/products/data/models/category_dto.dart';
import 'package:shoplite/features/products/data/models/product_dto.dart';
import 'package:shoplite/features/products/data/models/product_page_dto.dart';
import 'package:shoplite/features/products/domain/entities/product.dart';
import 'package:shoplite/features/products/domain/entities/product_page.dart';

// A test-only boundary verifies parsing failures without adding Phase 2's
// remote data source or making API requests.
final class _ParsingBoundary extends BaseRemoteDataSource {
  Future<ProductPage> parse(Map<String, dynamic> json) =>
      guard(() async => ProductPageDto.fromJson(json).toEntity());
}

Map<String, dynamic> pageJson() =>
    jsonDecode(
          File('test/fixtures/products/product_page.json').readAsStringSync(),
        )
        as Map<String, dynamic>;

Map<String, dynamic> productJson() =>
    (pageJson()['items'] as List).single as Map<String, dynamic>;

void main() {
  test('maps every product field and preserves VND scale zero', () {
    final product = ProductDto.fromJson(productJson()).toEntity();
    expect(product.id, 7001);
    expect(product.title, 'Desk lamp');
    expect(product.description, 'Adjustable desk lamp');
    expect(product.category, 'home-decoration');
    expect(product.price, 250000.0);
    expect(product.rating, 4.5);
    expect(product.stock, 12);
    expect(product.thumbnail, 'https://placehold.co/600x400?text=Product-7001');
    expect(product.imageUrls, [product.thumbnail]);
    expect(product.brand, isNull);
  });

  test('brand accepts missing, null and string values', () {
    final json = productJson()..remove('brand');
    expect(ProductDto.fromJson(json).toEntity().brand, isNull);
    json['brand'] = null;
    expect(ProductDto.fromJson(json).toEntity().brand, isNull);
    json['brand'] = 'Example';
    expect(ProductDto.fromJson(json).toEntity().brand, 'Example');
  });

  test('ratings accept integer and decimal JSON numbers', () {
    for (final rating in [4, 4.5]) {
      final json = productJson()..['rating'] = rating;
      expect(ProductDto.fromJson(json).toEntity().rating, rating.toDouble());
    }
  });

  test('empty description, images and zero numeric values are valid', () {
    final json = productJson()
      ..['description'] = ''
      ..['images'] = <String>[]
      ..['price_minor'] = 0
      ..['rating'] = 0
      ..['stock'] = 0;
    final product = ProductDto.fromJson(json).toEntity();
    expect(product.description, isEmpty);
    expect(product.imageUrls, isEmpty);
    expect(product.price, 0);
    expect(product.rating, 0);
    expect(product.stock, 0);
  });

  test('maps first-page metadata and reports more items', () {
    final page = ProductPageDto.fromJson(pageJson()).toEntity();
    expect(page.items.single.id, 7001);
    expect(page.total, 2);
    expect(page.skip, 0);
    expect(page.limit, 1);
    expect(page.hasMore, isTrue);
  });

  test('last page reports no more items', () {
    final json = pageJson()..['offset'] = 1;
    expect(ProductPageDto.fromJson(json).toEntity().hasMore, isFalse);
  });

  test('empty catalog and offset beyond total report no more items', () {
    for (final offset in [0, 10]) {
      final json = pageJson()
        ..['items'] = <Object>[]
        ..['total'] = 0
        ..['offset'] = offset;
      final page = ProductPageDto.fromJson(json).toEntity();
      expect(page.items, isEmpty);
      expect(page.skip, offset);
      expect(page.hasMore, isFalse);
    }
  });

  test('locally empty search pages use the server offset and limit', () {
    final first = ProductPage(items: [], total: 2, skip: 0, limit: 1);
    final last = ProductPage(items: [], total: 2, skip: 1, limit: 1);
    expect(first.nextSkip, 1);
    expect(first.hasMore, isTrue);
    expect(last.nextSkip, 2);
    expect(last.hasMore, isFalse);
  });

  test('maps category object slugs and display names', () {
    final json =
        jsonDecode(
              File('test/fixtures/products/categories.json').readAsStringSync(),
            )
            as List;
    final categories = json
        .map(
          (item) =>
              CategoryDto.fromJson(item as Map<String, dynamic>).toEntity(),
        )
        .toList();
    expect(categories.map((item) => item.slug), [
      'home-decoration',
      'smartphones',
      'sports',
    ]);
    expect(categories.first.displayName, 'Home Decoration');
  });

  test('domain list constructors copy input and prevent mutation', () {
    final product = ProductDto.fromJson(productJson()).toEntity();
    final images = ['https://example.com/image.png'];
    final copy = Product(
      id: product.id,
      title: product.title,
      description: product.description,
      category: product.category,
      price: product.price,
      rating: product.rating,
      stock: product.stock,
      thumbnail: product.thumbnail,
      imageUrls: images,
    );
    images.clear();
    expect(copy.imageUrls, hasLength(1));
    expect(() => copy.imageUrls.clear(), throwsUnsupportedError);
    final items = [copy];
    final page = ProductPage(items: items, total: 1, skip: 0, limit: 1);
    items.clear();
    expect(page.items, hasLength(1));
    expect(() => page.items.clear(), throwsUnsupportedError);
  });

  test('Freezed DTO lists cannot be mutated and support JSON round trips', () {
    final dto = ProductPageDto.fromJson(pageJson());
    expect(ProductPageDto.fromJson(dto.toJson()), dto);
    expect(() => dto.items.clear(), throwsUnsupportedError);
    expect(() => dto.items.single.images.clear(), throwsUnsupportedError);
    const category = CategoryDto(slug: 'sports', name: 'Sports');
    expect(CategoryDto.fromJson(category.toJson()), category);
  });

  test(
    'non-list items and malformed nested products become ParseFailure',
    () async {
      final boundary = _ParsingBoundary();
      for (final items in [
        'invalid',
        null,
        [42],
        [<String, dynamic>{}],
      ]) {
        final json = pageJson()..['items'] = items;
        await expectLater(boundary.parse(json), throwsA(isA<ParseFailure>()));
      }
    },
  );

  test(
    'fractional integer fields are rejected rather than truncated',
    () async {
      final boundary = _ParsingBoundary();
      for (final field in ['price_minor', 'id', 'stock']) {
        final product = productJson()..[field] = 1.5;
        final json = pageJson()..['items'] = [product];
        await expectLater(boundary.parse(json), throwsA(isA<ParseFailure>()));
      }
      for (final field in ['total', 'offset', 'limit']) {
        final json = pageJson()..[field] = 1.5;
        await expectLater(boundary.parse(json), throwsA(isA<ParseFailure>()));
      }
    },
  );

  test('invalid product values become ParseFailure', () async {
    final boundary = _ParsingBoundary();
    final invalidValues = <String, Object?>{
      'id': 0,
      'title': '',
      'category': 'Invalid Slug',
      'price_minor': -1,
      'currency': 'USD',
      'rating': 6,
      'stock': -1,
      'thumbnail': 'file:///image.png',
      'images': ['invalid'],
      'brand': 42,
    };
    for (final entry in invalidValues.entries) {
      final product = productJson()..[entry.key] = entry.value;
      final json = pageJson()..['items'] = [product];
      await expectLater(
        boundary.parse(json),
        throwsA(isA<ParseFailure>()),
        reason: entry.key,
      );
    }
  });

  test('invalid pagination becomes ParseFailure', () async {
    final boundary = _ParsingBoundary();
    for (final entry in {'total': -1, 'offset': -1, 'limit': 0}.entries) {
      final json = pageJson()..[entry.key] = entry.value;
      await expectLater(boundary.parse(json), throwsA(isA<ParseFailure>()));
    }
  });

  test('malformed category objects are rejected', () {
    for (final json in <Map<String, dynamic>>[
      {},
      {'slug': 'sports'},
      {'slug': 'sports', 'name': 3},
      {'slug': 'Sports', 'name': 'Sports'},
      {'slug': 'sports', 'name': ' Sports '},
    ]) {
      expect(
        () => CategoryDto.fromJson(json),
        throwsA(anyOf(isA<TypeError>(), isA<FormatException>())),
      );
    }
  });
}
