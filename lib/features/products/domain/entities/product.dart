/// Catalog price is expressed in VND (scale zero).
final class Product {
  Product({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.price,
    required this.rating,
    required this.stock,
    required this.thumbnail,
    required List<String> imageUrls,
    this.brand,
  }) : imageUrls = List.unmodifiable(imageUrls);

  final int id;
  final String title;
  final String description;
  final String category;
  final double price;
  final double rating;
  final int stock;
  final String thumbnail;
  final List<String> imageUrls;
  final String? brand;
}
