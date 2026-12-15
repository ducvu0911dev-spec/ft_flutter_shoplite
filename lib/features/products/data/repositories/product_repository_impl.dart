import '../../domain/entities/category.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_page.dart';
import '../../domain/repositories/product_repository.dart';
import '../datasources/product_remote_data_source.dart';

final class ProductRepositoryImpl implements ProductRepository {
  const ProductRepositoryImpl({
    required ProductRemoteDataSource remoteDataSource,
  }) : _remoteDataSource = remoteDataSource;

  final ProductRemoteDataSource _remoteDataSource;

  @override
  Future<ProductPage> getProducts({
    int limit = ProductPage.defaultLimit,
    int skip = 0,
    String? query,
    String? category,
  }) async {
    final search = query?.trim() ?? '';
    final slug = category?.trim() ?? '';
    if (search.isNotEmpty) {
      final page = await _remoteDataSource.searchProducts(
        query: search,
        limit: limit,
        skip: skip,
      );
      if (slug.isEmpty) return page;
      // Filtering follows server pagination; retain search metadata unchanged.
      return ProductPage(
        items: page.items.where((product) => product.category == slug).toList(),
        total: page.total,
        skip: page.skip,
        limit: page.limit,
      );
    }
    if (slug.isNotEmpty) {
      return _remoteDataSource.getProductsByCategory(
        category: slug,
        limit: limit,
        skip: skip,
      );
    }
    return _remoteDataSource.getProducts(limit: limit, skip: skip);
  }

  @override
  Future<Product> getProductById(int id) =>
      _remoteDataSource.getProductById(id);

  @override
  Future<List<Category>> getCategories() => _remoteDataSource.getCategories();
}
