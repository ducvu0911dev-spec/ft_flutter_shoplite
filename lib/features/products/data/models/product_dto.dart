// Freezed forwards constructor annotations to generated fields.
// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/product.dart';
import 'catalog_json.dart';

part 'product_dto.freezed.dart';
part 'product_dto.g.dart';

@freezed
abstract class ProductDto with _$ProductDto {
  const ProductDto._();

  const factory ProductDto({
    @JsonKey(fromJson: catalogInteger) required int id,
    required String title,
    required String description,
    required String category,
    @JsonKey(name: 'price_minor', fromJson: catalogInteger)
    required int priceMinor,
    required String currency,
    required double rating,
    @JsonKey(fromJson: catalogInteger) required int stock,
    required String thumbnail,
    required List<String> images,
    String? brand,
  }) = _ProductDto;

  factory ProductDto.fromJson(Map<String, dynamic> json) =>
      _$ProductDtoFromJson(json).._validate();

  Product toEntity() {
    _validate();
    return Product(
      id: id,
      title: title,
      description: description,
      category: category,
      price: priceMinor.toDouble(),
      rating: rating,
      stock: stock,
      thumbnail: thumbnail,
      imageUrls: images,
      brand: brand,
    );
  }

  void _validate() {
    if (id <= 0 ||
        title.trim().isEmpty ||
        priceMinor < 0 ||
        currency != 'VND' ||
        !rating.isFinite ||
        rating < 0 ||
        rating > 5 ||
        stock < 0) {
      throw const FormatException('Invalid catalog product.');
    }
    validateCategorySlug(category);
    for (final value in [thumbnail, ...images]) {
      final uri = Uri.tryParse(value);
      if (uri == null ||
          !uri.hasAuthority ||
          uri.host.isEmpty ||
          (uri.scheme != 'http' && uri.scheme != 'https')) {
        throw const FormatException('Invalid product image URL.');
      }
    }
  }
}
