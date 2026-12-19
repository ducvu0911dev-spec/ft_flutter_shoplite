import '../../../../core/error/app_failure.dart';
import '../../../products/domain/entities/product.dart';

enum FavoritesStatus { loading, ready, failure }

final class FavoritesState {
  const FavoritesState.loading()
    : status = FavoritesStatus.loading,
      items = const [],
      failure = null;

  FavoritesState.ready(Iterable<Product> items, {this.failure})
    : status = FavoritesStatus.ready,
      items = List.unmodifiable(items);

  const FavoritesState.failure(this.failure)
    : status = FavoritesStatus.failure,
      items = const [];

  final FavoritesStatus status;
  final List<Product> items;
  final AppFailure? failure;

  bool isFavorite(int productId) => items.any((item) => item.id == productId);
}
