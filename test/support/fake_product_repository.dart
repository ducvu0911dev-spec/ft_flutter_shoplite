import 'package:shoplite/features/products/domain/entities/category.dart';
import 'package:shoplite/features/products/domain/entities/product.dart';
import 'package:shoplite/features/products/domain/entities/product_page.dart';
import 'package:shoplite/features/products/domain/repositories/product_repository.dart';

final class FakeProductRepository implements ProductRepository {
  FakeProductRepository({this.onGetProducts});

  final Future<ProductPage> Function()? onGetProducts;
  final requests = <({int skip, String? query, String? category})>[];
  int get productCalls => requests.length;
  int categoryCalls = 0;

  @override
  Future<ProductPage> getProducts({
    int limit = 20,
    int skip = 0,
    String? query,
    String? category,
  }) async {
    requests.add((skip: skip, query: query, category: category));
    return onGetProducts?.call() ?? catalogPage(const []);
  }

  @override
  Future<List<Category>> getCategories() async {
    categoryCalls++;
    return const [Category(slug: 'sports', displayName: 'Sports')];
  }
}

ProductPage catalogPage(List<Product> items) =>
    ProductPage(items: items, total: items.length, skip: 0, limit: 20);

Product catalogProduct({int id = 1, String title = 'Football'}) => Product(
  id: id,
  title: title,
  description: 'Size 5',
  category: 'sports',
  price: 250000,
  rating: 4.5,
  stock: 3,
  thumbnail: 'https://example.invalid/catalog/$id.jpg',
  imageUrls: const [],
);
