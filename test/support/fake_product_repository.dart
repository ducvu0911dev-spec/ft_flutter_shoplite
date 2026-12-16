import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/features/products/domain/entities/category.dart';
import 'package:shoplite/features/products/domain/entities/product.dart';
import 'package:shoplite/features/products/domain/entities/product_page.dart';
import 'package:shoplite/features/products/domain/repositories/product_repository.dart';

final class FakeProductRepository implements ProductRepository {
  FakeProductRepository({
    this.onGetProducts,
    this.onGetProductById,
    this.onGetPage,
  });

  final Future<ProductPage> Function()? onGetProducts;
  final Future<Product> Function(int id)? onGetProductById;
  final Future<ProductPage> Function(int skip)? onGetPage;
  final detailRequests = <int>[];
  final requests = <({int skip, String? query, String? category})>[];
  final forceRefreshFlags = <bool>[];
  int get productCalls => requests.length;
  int categoryCalls = 0;

  @override
  Future<ProductPage> getProducts({
    int limit = 20,
    int skip = 0,
    String? query,
    String? category,
    bool forceRefresh = false,
  }) async {
    requests.add((skip: skip, query: query, category: category));
    forceRefreshFlags.add(forceRefresh);
    return onGetPage?.call(skip) ??
        onGetProducts?.call() ??
        catalogPage(const []);
  }

  @override
  Future<Product> getProductById(int id) async {
    detailRequests.add(id);
    return onGetProductById?.call(id) ?? (throw const ServerFailure(404));
  }

  @override
  Future<List<Category>> getCategories() async {
    categoryCalls++;
    return const [Category(slug: 'sports', displayName: 'Sports')];
  }
}

ProductPage catalogPage(List<Product> items, {bool isStale = false}) =>
    ProductPage(
      items: items,
      total: items.length,
      skip: 0,
      limit: 20,
      isStale: isStale,
    );

Product catalogProduct({
  int id = 1,
  String title = 'Football',
  double price = 250000,
  int stock = 3,
}) => Product(
  id: id,
  title: title,
  description: 'Size 5',
  category: 'sports',
  price: price,
  rating: 4.5,
  stock: stock,
  thumbnail: 'https://example.invalid/catalog/$id.jpg',
  imageUrls: const [],
);
