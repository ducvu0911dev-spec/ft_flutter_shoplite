import 'dart:convert';

import 'package:hive/hive.dart';

import '../models/cart_item_dto.dart';

final class CartLocalDataSource {
  const CartLocalDataSource(this._box);

  static const boxName = 'cart';
  static const _cartKey = 'snapshot';
  static const _schemaVersion = 1;

  final Box<String> _box;

  static Future<CartLocalDataSource> open() async =>
      CartLocalDataSource(await Hive.openBox<String>(boxName));

  Future<List<CartItemDto>> loadCart() async {
    final storedCart = _box.get(_cartKey);
    if (storedCart == null) return const [];

    try {
      if (jsonDecode(storedCart) case {
        'schemaVersion': final int version,
        'items': final List<Object?> items,
      } when version == _schemaVersion) {
        return items.map(CartItemDto.fromJson).toList();
      }
      throw const FormatException('Invalid cart snapshot.');
    } on FormatException {
      await _box.delete(_cartKey);
      return const [];
    }
  }

  Future<void> saveCart(List<CartItemDto> items) => _box.put(
    _cartKey,
    jsonEncode({
      'schemaVersion': _schemaVersion,
      'items': items.map((item) => item.toJson()).toList(),
    }),
  );
}
