import 'dart:convert';

import 'package:hive/hive.dart';

import '../models/favorite_product_dto.dart';

final class FavoritesLocalDataSource {
  const FavoritesLocalDataSource(this._box);

  static const boxName = 'favorites';
  static const _snapshotKey = 'snapshot';
  static const _schemaVersion = 1;

  final Box<Object> _box;

  static Future<FavoritesLocalDataSource> open() async =>
      FavoritesLocalDataSource(await Hive.openBox<Object>(boxName));

  Future<List<FavoriteProductDto>> loadFavorites() async {
    final stored = _box.get(_snapshotKey);
    if (stored == null) return const [];

    try {
      final decoded = stored is String ? jsonDecode(stored) : null;
      if (decoded case {
        'schemaVersion': final int version,
        'items': final List<Object?> items,
      } when version == _schemaVersion) {
        return items.map(FavoriteProductDto.fromJson).toList();
      }
      throw const FormatException('Invalid favorites snapshot.');
    } on FormatException {
      await _box.delete(_snapshotKey);
      return const [];
    }
  }

  Future<void> saveFavorites(List<FavoriteProductDto> products) => _box.put(
    _snapshotKey,
    jsonEncode({
      'schemaVersion': _schemaVersion,
      'items': products.map((product) => product.toJson()).toList(),
    }),
  );
}
