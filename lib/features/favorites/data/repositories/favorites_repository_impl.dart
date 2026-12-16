import '../../../products/domain/entities/product.dart';
import '../../domain/repositories/favorites_repository.dart';
import '../datasources/favorites_local_data_source.dart';
import '../models/favorite_product_dto.dart';

final class FavoritesRepositoryImpl implements FavoritesRepository {
  const FavoritesRepositoryImpl(this._localDataSource);

  final FavoritesLocalDataSource _localDataSource;

  @override
  Future<List<Product>> loadFavorites() async {
    final products = await _localDataSource.loadFavorites();
    return List.unmodifiable(products.map((product) => product.toEntity()));
  }

  @override
  Future<void> saveFavorites(List<Product> products) => _localDataSource
      .saveFavorites(products.map(FavoriteProductDto.fromEntity).toList());
}
