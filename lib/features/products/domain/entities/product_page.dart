import 'product.dart';

final class ProductPage {
  ProductPage({
    required List<Product> items,
    required this.total,
    required this.skip,
    required this.limit,
    this.isStale = false,
  }) : items = List.unmodifiable(items);

  static const defaultLimit = 20;

  final List<Product> items;
  final int total;
  final int skip;
  final int limit;
  final bool isStale;

  int get nextSkip => skip + limit;

  /// Local category filtering can leave fewer items than the server limit.
  bool get hasMore => nextSkip < total;
}
