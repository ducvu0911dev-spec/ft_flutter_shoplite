import '../../../products/domain/entities/product.dart';

final class FavoriteProductDto {
  const FavoriteProductDto.fromEntity(this._product);

  factory FavoriteProductDto.fromJson(Object? json) {
    if (json
        case {
          'id': final int id,
          'title': final String title,
          'description': final String description,
          'category': final String category,
          'price': final num price,
          'rating': final num rating,
          'stock': final int stock,
          'thumbnail': final String thumbnail,
          'imageUrls': final List<Object?> imageUrls,
          'brand': final String? brand,
        }
        when id > 0 &&
            title.trim().isNotEmpty &&
            category.trim().isNotEmpty &&
            price.isFinite &&
            price >= 0 &&
            rating >= 0 &&
            rating <= 5 &&
            stock >= 0 &&
            imageUrls.every((url) => url is String)) {
      return FavoriteProductDto.fromEntity(
        Product(
          id: id,
          title: title,
          description: description,
          category: category,
          price: price.toDouble(),
          rating: rating.toDouble(),
          stock: stock,
          thumbnail: thumbnail,
          imageUrls: imageUrls.cast<String>(),
          brand: brand,
        ),
      );
    }
    throw const FormatException('Invalid favorite product.');
  }

  final Product _product;

  Product toEntity() => _product;

  Map<String, Object?> toJson() => {
    'id': _product.id,
    'title': _product.title,
    'description': _product.description,
    'category': _product.category,
    'price': _product.price,
    'rating': _product.rating,
    'stock': _product.stock,
    'thumbnail': _product.thumbnail,
    'imageUrls': _product.imageUrls,
    'brand': _product.brand,
  };
}
