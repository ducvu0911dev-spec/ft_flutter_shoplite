import '../../../products/domain/entities/product.dart';

sealed class FavoritesEvent {
  const FavoritesEvent();
}

final class FavoritesStarted extends FavoritesEvent {
  const FavoritesStarted();
}

final class FavoriteToggled extends FavoritesEvent {
  const FavoriteToggled(this.product);

  final Product product;
}
