import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../domain/entities/category.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_page.dart';
import '../../domain/repositories/product_repository.dart';
import '../datasources/product_remote_data_source.dart';
import '../models/category_dto.dart';
import '../models/product_page_dto.dart';
import 'product_cache_policy.dart';

final class ProductRepositoryImpl implements ProductRepository {
  const ProductRepositoryImpl({
    required ProductRemoteDataSource remoteDataSource,
    required ProductCachePolicy cachePolicy,
  }) : _remoteDataSource = remoteDataSource,
       _cachePolicy = cachePolicy;

  final ProductRemoteDataSource _remoteDataSource;
  final ProductCachePolicy _cachePolicy;

  @override
  Future<ProductPage> getProducts({
    int limit = ProductPage.defaultLimit,
    int skip = 0,
    String? query,
    String? category,
    bool forceRefresh = false,
  }) async {
    final search = query?.trim() ?? '';
    final slug = category?.trim() ?? '';
    final request = jsonEncode([search, slug, skip, limit]);
    final key = 'page:${sha256.convert(utf8.encode(request))}';
    final (data: page, :isStale) = await _cachePolicy.load(
      key: key,
      decode: ProductPageDto.decodeResponse,
      fetch: () => switch ((search, slug)) {
        (final query, _) when query.isNotEmpty =>
          _remoteDataSource.searchProducts(
            query: query,
            limit: limit,
            skip: skip,
          ),
        (_, final category) when category.isNotEmpty =>
          _remoteDataSource.getProductsByCategory(
            category: category,
            limit: limit,
            skip: skip,
          ),
        _ => _remoteDataSource.getProducts(limit: limit, skip: skip),
      },
      forceRefresh: forceRefresh,
    );
    final filterSearchResults = search.isNotEmpty && slug.isNotEmpty;
    if (!filterSearchResults && !isStale) return page;

    // Filtering follows server pagination and preserves its metadata.
    return ProductPage(
      items: filterSearchResults
          ? page.items.where((product) => product.category == slug).toList()
          : page.items,
      total: page.total,
      skip: page.skip,
      limit: page.limit,
      isStale: isStale,
    );
  }

  @override
  Future<Product> getProductById(int id) =>
      _remoteDataSource.getProductById(id);

  @override
  Future<List<Category>> getCategories() async {
    final result = await _cachePolicy.load(
      key: 'categories',
      decode: CategoryDto.decodeResponse,
      fetch: _remoteDataSource.getCategories,
    );
    return result.data;
  }
}
