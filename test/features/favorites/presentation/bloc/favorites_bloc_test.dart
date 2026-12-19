import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/features/favorites/presentation/bloc/favorites_bloc.dart';
import 'package:shoplite/features/favorites/presentation/bloc/favorites_event.dart';
import 'package:shoplite/features/favorites/presentation/bloc/favorites_state.dart';
import 'package:shoplite/features/products/domain/entities/product.dart';

import '../../../../support/fake_favorites_repository.dart';
import '../../../../support/fake_product_repository.dart';

void main() {
  test(
    'queues toggles behind restore and saves each change in order',
    () async {
      final product = catalogProduct();
      final pendingRestore = Completer<List<Product>>();
      final pendingSave = Completer<void>();
      final savedIds = <List<int>>[];
      final repository = FakeFavoritesRepository();
      repository.onLoad = () => pendingRestore.future;
      repository.onSave = (items) async {
        savedIds.add(items.map((item) => item.id).toList());
        if (savedIds.length == 1) await pendingSave.future;
      };
      final bloc = FavoritesBloc(repository: repository);
      addTearDown(bloc.close);
      final updates = bloc.stream.take(3).toList();
      final firstToggle = bloc.stream.firstWhere(
        (state) => state.isFavorite(product.id),
      );

      bloc.add(const FavoritesStarted());
      bloc.add(FavoriteToggled(product));
      bloc.add(FavoriteToggled(catalogProduct(id: product.id)));
      expect(bloc.state.status, FavoritesStatus.loading);
      expect(savedIds, isEmpty);

      pendingRestore.complete([]);
      final visible = await firstToggle;
      expect(visible.items.clear, throwsUnsupportedError);
      expect(savedIds, [
        [product.id],
      ]);

      pendingSave.complete();
      expect((await updates).map((state) => state.items), [
        isEmpty,
        [product],
        isEmpty,
      ]);
      expect(savedIds, [
        [product.id],
        isEmpty,
      ]);
    },
  );

  test('rolls back a failed save and accepts the next toggle', () async {
    final repository = FakeFavoritesRepository()
      ..onSave = (_) async => throw StateError('Save failed');
    final bloc = FavoritesBloc(repository: repository);
    addTearDown(bloc.close);
    final product = catalogProduct();
    final ready = bloc.stream.first;
    bloc.add(const FavoritesStarted());
    final previous = await ready;

    final changes = bloc.stream.take(2).toList();
    bloc.add(FavoriteToggled(product));
    final [selected, rolledBack] = await changes;
    expect(selected.items, [product]);
    expect(rolledBack.items, previous.items);
    expect(rolledBack.failure, const UnknownFailure());
    expect(await repository.loadFavorites(), isEmpty);

    final saved = Completer<void>();
    repository.onSave = (_) async => saved.complete();
    final retried = bloc.stream.first;
    bloc.add(FavoriteToggled(product));
    expect((await retried).items, [product]);
    await saved.future;
  });

  test('a failed restore is distinct from an empty favorites list', () async {
    final repository = FakeFavoritesRepository()
      ..onLoad = () async => throw StateError('storage unavailable');
    final bloc = FavoritesBloc(repository: repository);
    addTearDown(bloc.close);
    final failure = bloc.stream.first;
    bloc.add(const FavoritesStarted());

    final failed = await failure;
    expect(failed.status, FavoritesStatus.failure);
    expect(failed.failure, const UnknownFailure());
  });
}
