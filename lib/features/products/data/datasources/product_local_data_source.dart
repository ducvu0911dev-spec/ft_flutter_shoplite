import 'dart:convert';

import 'package:hive/hive.dart';

final class ProductLocalDataSource {
  const ProductLocalDataSource(this._box);

  static const boxName = 'products_cache';

  final Box<Object> _box;

  static Future<ProductLocalDataSource> open() async =>
      ProductLocalDataSource(await Hive.openBox<Object>(boxName));

  Future<({DateTime cachedAt, T data})?> read<T>(
    String key,
    T Function(Object?) decode,
  ) async {
    final stored = _box.get(key);
    if (stored == null) return null;

    try {
      if (stored is! String) {
        throw const FormatException('Invalid product cache entry.');
      }
      if (jsonDecode(stored) case {
        'cachedAt': final String timestamp,
        'response': final Object? response,
      }) {
        final cachedAt = DateTime.parse(timestamp);
        if (cachedAt.isUtc && cachedAt.toIso8601String() == timestamp) {
          return (cachedAt: cachedAt, data: decode(response));
        }
      }
      throw const FormatException('Invalid product cache entry.');
    } catch (error) {
      if (error is! FormatException && error is! TypeError) rethrow;
      await _box.delete(key);
      return null;
    }
  }

  Future<void> write(String key, DateTime cachedAt, Object? response) =>
      _box.put(
        key,
        jsonEncode({
          'cachedAt': cachedAt.toUtc().toIso8601String(),
          'response': response,
        }),
      );
}
