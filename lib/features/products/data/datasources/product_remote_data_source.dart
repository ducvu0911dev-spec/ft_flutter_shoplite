import 'package:dio/dio.dart';

import '../../../../core/network/base_remote_data_source.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_page.dart';
import '../models/category_dto.dart';
import '../models/product_dto.dart';
import '../models/product_page_dto.dart';

final class ProductRemoteDataSource extends BaseRemoteDataSource {
  const ProductRemoteDataSource(this._dio);

  static const _productsPath = 'products';
  static const _searchPath = 'products/search';
  static const _categoryPath = 'products/category/';
  static const _categoriesPath = 'categories';
  static const _limitParameter = 'limit';
  static const _offsetParameter = 'offset';
  static const _queryParameter = 'q';

  final Dio _dio;

  Future<ProductPage> getProducts({
    int limit = ProductPage.defaultLimit,
    int skip = 0,
  }) => _getPage(_productsPath, limit: limit, skip: skip);

  Future<ProductPage> searchProducts({
    required String query,
    int limit = ProductPage.defaultLimit,
    int skip = 0,
  }) => _getPage(_searchPath, limit: limit, skip: skip, query: query);

  Future<ProductPage> getProductsByCategory({
    required String category,
    int limit = ProductPage.defaultLimit,
    int skip = 0,
  }) => _getPage(
    '$_categoryPath${Uri.encodeComponent(category)}',
    limit: limit,
    skip: skip,
  );

  Future<ProductPage> _getPage(
    String path, {
    required int limit,
    required int skip,
    String? query,
  }) => guard(() async {
    final response = await _dio.get<Object?>(
      path,
      queryParameters: {
        _limitParameter: limit,
        _offsetParameter: skip,
        if (query != null) _queryParameter: query,
      },
    );
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid product page response.');
    }
    // Keep decoding and DTO-to-domain validation in the guarded boundary.
    return ProductPageDto.fromJson(data).toEntity();
  });

  Future<Product> getProductById(int id) => guard(() async {
    final response = await _dio.get<Object?>('$_productsPath/$id');
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid product response.');
    }
    return ProductDto.fromJson(data).toEntity();
  });

  Future<List<Category>> getCategories() => guard(() async {
    final response = await _dio.get<Object?>(_categoriesPath);
    final data = response.data;
    if (data is! List) {
      throw const FormatException('Invalid categories response.');
    }
    return List.unmodifiable(
      data.map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Invalid category response.');
        }
        return CategoryDto.fromJson(item).toEntity();
      }),
    );
  });
}
