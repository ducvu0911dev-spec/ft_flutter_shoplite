import 'package:shoplite/features/cart/domain/entities/cart_item.dart';
import 'package:shoplite/features/cart/domain/repositories/cart_repository.dart';

class FakeCartRepository implements CartRepository {
  FakeCartRepository({List<CartItem> items = const []})
    : items = List.unmodifiable(items);

  List<CartItem> items;
  Future<List<CartItem>> Function()? onLoad;
  Future<void> Function(List<CartItem>)? onSave;
  int loadCalls = 0;
  final saves = <List<CartItem>>[];

  @override
  Future<List<CartItem>> loadCart() async {
    loadCalls++;
    return onLoad == null ? items : onLoad!();
  }

  @override
  Future<void> saveCart(List<CartItem> items) async {
    final snapshot = List<CartItem>.unmodifiable(items);
    saves.add(snapshot);
    await onSave?.call(snapshot);
    this.items = snapshot;
  }
}
