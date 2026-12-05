import 'product.dart';

final class ProductPage {
  ProductPage({
    required List<Product> items,
    required this.total,
    required this.skip,
    required this.limit,
  }) : items = List.unmodifiable(items);

  final List<Product> items;
  final int total;
  final int skip;
  final int limit;

  /// Local filtering can make this true even on the last server search page.
  /// Advance subsequent requests by limit, not by the retained item count.
  bool get hasMore => skip + items.length < total;
}
