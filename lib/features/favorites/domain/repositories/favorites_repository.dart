import '../../../products/domain/entities/product.dart';

abstract interface class FavoritesRepository {
  Future<List<Product>> loadFavorites();

  Future<void> saveFavorites(List<Product> products);
}
