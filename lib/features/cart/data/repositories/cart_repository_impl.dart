import '../../domain/entities/cart_item.dart';
import '../../domain/repositories/cart_repository.dart';
import '../datasources/cart_local_data_source.dart';
import '../models/cart_item_dto.dart';

final class CartRepositoryImpl implements CartRepository {
  const CartRepositoryImpl(this._localDataSource);

  final CartLocalDataSource _localDataSource;

  @override
  Future<List<CartItem>> loadCart() async {
    final items = await _localDataSource.loadCart();
    return List.unmodifiable(items.map((item) => item.toEntity()));
  }

  @override
  Future<void> saveCart(List<CartItem> items) =>
      _localDataSource.saveCart(items.map(CartItemDto.fromEntity).toList());
}
