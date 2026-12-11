import '../entities/category.dart';
import '../entities/product_page.dart';
import '../repositories/product_repository.dart';

/// Loads the initial unfiltered page and categories concurrently.
final class GetCatalogStart {
  const GetCatalogStart(this._repository);

  final ProductRepository _repository;

  /// Throws the original repository failure as soon as either request fails.
  /// The other request is not cancelled; Future.wait still observes its errors.
  Future<({ProductPage page, List<Category> categories})> call({
    int limit = ProductPage.defaultLimit,
  }) async {
    final results = await Future.wait<Object>([
      _repository.getProducts(limit: limit, skip: 0),
      _repository.getCategories(),
    ], eagerError: true);
    return (
      page: results[0] as ProductPage,
      categories: List<Category>.unmodifiable(results[1] as List<Category>),
    );
  }
}
