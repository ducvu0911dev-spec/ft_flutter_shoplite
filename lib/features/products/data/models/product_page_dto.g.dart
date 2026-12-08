// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'product_page_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ProductPageDto _$ProductPageDtoFromJson(Map<String, dynamic> json) =>
    _ProductPageDto(
      items: (json['items'] as List<dynamic>)
          .map((e) => ProductDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      total: catalogInteger(json['total']),
      offset: catalogInteger(json['offset']),
      limit: catalogInteger(json['limit']),
    );

Map<String, dynamic> _$ProductPageDtoToJson(_ProductPageDto instance) =>
    <String, dynamic>{
      'items': instance.items.map((e) => e.toJson()).toList(),
      'total': instance.total,
      'offset': instance.offset,
      'limit': instance.limit,
    };
