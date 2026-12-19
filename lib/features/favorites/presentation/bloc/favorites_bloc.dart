import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';

import '../../../../core/error/app_error_reporter.dart';
import '../../../products/domain/entities/product.dart';
import '../../domain/repositories/favorites_repository.dart';
import 'favorites_event.dart';
import 'favorites_state.dart';

final class FavoritesBloc extends Bloc<FavoritesEvent, FavoritesState> {
  FavoritesBloc({required FavoritesRepository repository})
    : _repository = repository,
      super(const FavoritesState.loading()) {
    on<FavoritesEvent>(_onEvent, transformer: sequential());
  }

  final FavoritesRepository _repository;

  Future<void> _onEvent(
    FavoritesEvent event,
    Emitter<FavoritesState> emit,
  ) async {
    switch (event) {
      case FavoritesStarted() when state.status != FavoritesStatus.ready:
        await _restore(emit);
      case FavoriteToggled(:final product)
          when state.status == FavoritesStatus.ready:
        await _toggle(product, emit);
      default:
        break;
    }
  }

  Future<void> _restore(Emitter<FavoritesState> emit) async {
    if (state.status == FavoritesStatus.failure) {
      emit(const FavoritesState.loading());
    }
    try {
      final products = await _repository.loadFavorites();
      if (!emit.isDone) emit(FavoritesState.ready(products));
    } catch (error, stackTrace) {
      final failure = reportUnexpectedFailure(error, stackTrace);
      if (!emit.isDone) emit(FavoritesState.failure(failure));
    }
  }

  Future<void> _toggle(Product product, Emitter<FavoritesState> emit) async {
    final previous = state;
    try {
      final updated = FavoritesState.ready(
        previous.isFavorite(product.id)
            ? previous.items.where((item) => item.id != product.id)
            : [...previous.items, product],
      );
      emit(updated);
      await _repository.saveFavorites(updated.items);
    } catch (error, stackTrace) {
      final failure = reportUnexpectedFailure(error, stackTrace);
      if (!emit.isDone) {
        emit(FavoritesState.ready(previous.items, failure: failure));
      }
    }
  }
}
