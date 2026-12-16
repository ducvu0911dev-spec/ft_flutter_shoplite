import '../entities/category.dart';
import '../entities/product.dart';
import '../entities/product_page.dart';

abstract interface class ProductRepository {
  /// Loads a page or throws an app-level failure.
  ///
  /// A nonempty query takes precedence over category. When both are present,
  /// category filters only the returned search page; total remains the server
  /// search total. Inputs are trimmed and empty strings treated as absent.
  /// A forced refresh attempts the network even when a fresh entry exists.
  Future<ProductPage> getProducts({
    int limit = ProductPage.defaultLimit,
    int skip = 0,
    String? query,
    String? category,
    bool forceRefresh = false,
  });

  Future<Product> getProductById(int id);

  Future<List<Category>> getCategories();
}
