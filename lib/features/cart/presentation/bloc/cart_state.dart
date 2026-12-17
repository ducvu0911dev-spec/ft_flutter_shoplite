import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/cart_item.dart';

part 'cart_state.freezed.dart';

enum CartStatus { loading, ready }

@Freezed(
  copyWith: false,
  map: FreezedMapOptions.none,
  when: FreezedWhenOptions.none,
)
final class CartState with _$CartState {
  CartState({this.status = CartStatus.loading, List<CartItem> items = const []})
    : items = List<CartItem>.unmodifiable(items);

  @override
  final CartStatus status;

  @override
  final List<CartItem> items;

  CartItem? itemForProduct(int productId) {
    for (final item in items) {
      if (item.productId == productId) return item;
    }
    return null;
  }

  int get totalQuantity =>
      items.fold(0, (total, item) => total + item.quantity);

  int get grandTotalInHundredths =>
      items.fold(0, (total, item) => total + item.lineTotalInHundredths);

  double get grandTotal => grandTotalInHundredths / 100;
}
