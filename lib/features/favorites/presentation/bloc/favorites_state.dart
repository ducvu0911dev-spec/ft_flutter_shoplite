import '../../../products/domain/entities/product.dart';

enum FavoritesStatus { loading, ready }

final class FavoritesState {
  const FavoritesState.loading()
    : status = FavoritesStatus.loading,
      items = const [];

  FavoritesState.ready(Iterable<Product> items)
    : status = FavoritesStatus.ready,
      items = List.unmodifiable(items);

  final FavoritesStatus status;
  final List<Product> items;

  bool isFavorite(int productId) => items.any((item) => item.id == productId);
}
