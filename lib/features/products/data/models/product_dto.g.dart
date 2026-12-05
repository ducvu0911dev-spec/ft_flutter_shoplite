// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'product_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ProductDto _$ProductDtoFromJson(Map<String, dynamic> json) => _ProductDto(
  id: catalogInteger(json['id']),
  title: json['title'] as String,
  description: json['description'] as String,
  category: json['category'] as String,
  priceMinor: catalogInteger(json['price_minor']),
  currency: json['currency'] as String,
  rating: (json['rating'] as num).toDouble(),
  stock: catalogInteger(json['stock']),
  thumbnail: json['thumbnail'] as String,
  images: (json['images'] as List<dynamic>).map((e) => e as String).toList(),
  brand: json['brand'] as String?,
);

Map<String, dynamic> _$ProductDtoToJson(_ProductDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'description': instance.description,
      'category': instance.category,
      'price_minor': instance.priceMinor,
      'currency': instance.currency,
      'rating': instance.rating,
      'stock': instance.stock,
      'thumbnail': instance.thumbnail,
      'images': instance.images,
      'brand': instance.brand,
    };
