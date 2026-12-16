import 'package:shoplite/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:shoplite/features/products/domain/entities/product.dart';

final class FakeFavoritesRepository implements FavoritesRepository {
  FakeFavoritesRepository({List<Product> products = const []})
    : _products = List.of(products);

  List<Product> _products;
  Future<List<Product>> Function()? onLoad;
  Future<void> Function(List<Product> products)? onSave;
  int loadCalls = 0;

  @override
  Future<List<Product>> loadFavorites() async {
    loadCalls++;
    return onLoad?.call() ?? List.of(_products);
  }

  @override
  Future<void> saveFavorites(List<Product> products) async {
    await onSave?.call(products);
    _products = List.of(products);
  }
}
