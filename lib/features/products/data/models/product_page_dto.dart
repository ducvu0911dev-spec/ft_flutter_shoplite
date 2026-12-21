// Freezed forwards constructor annotations to generated fields.
// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/product_page.dart';
import 'catalog_json.dart';
import 'product_dto.dart';

part 'product_page_dto.freezed.dart';
part 'product_page_dto.g.dart';

@freezed
abstract class ProductPageDto with _$ProductPageDto {
  const ProductPageDto._();

  const factory ProductPageDto({
    required List<ProductDto> items,
    @JsonKey(fromJson: catalogInteger) required int total,
    @JsonKey(name: 'offset', fromJson: catalogInteger) required int offset,
    @JsonKey(fromJson: catalogInteger) required int limit,
  }) = _ProductPageDto;

  factory ProductPageDto.fromJson(Map<String, dynamic> json) =>
      _$ProductPageDtoFromJson(json).._validate();

  static ProductPage decodeResponse(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Invalid product page response.');
    }
    return ProductPageDto.fromJson(json).toEntity();
  }

  ProductPage toEntity() {
    _validate();
    return ProductPage(
      items: items.map((item) => item.toEntity()).toList(),
      total: total,
      skip: offset,
      limit: limit,
    );
  }

  void _validate() {
    if (total < 0 || offset < 0 || limit <= 0) {
      throw const FormatException('Invalid catalog pagination.');
    }
  }
}
