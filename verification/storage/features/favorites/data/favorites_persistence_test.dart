import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:shoplite/features/favorites/data/datasources/favorites_local_data_source.dart';
import 'package:shoplite/features/favorites/data/models/favorite_product_dto.dart';
import 'package:shoplite/features/favorites/data/repositories/favorites_repository_impl.dart';
import 'package:shoplite/features/favorites/presentation/bloc/favorites_bloc.dart';
import 'package:shoplite/features/favorites/presentation/bloc/favorites_event.dart';
import 'package:shoplite/features/favorites/presentation/bloc/favorites_state.dart';
import 'package:shoplite/features/products/domain/entities/product.dart';

import '../../../../../test/support/fake_product_repository.dart';

void main() {
  late Box<Object> box;
  late FavoritesRepositoryImpl repository;

  Future<void> openFavorites() async {
    box = await Hive.openBox<Object>(FavoritesLocalDataSource.boxName);
    repository = FavoritesRepositoryImpl(FavoritesLocalDataSource(box));
  }

  Future<FavoritesBloc> restoreFavorites() async {
    final bloc = FavoritesBloc(repository: repository);
    addTearDown(bloc.close);
    final restored = bloc.stream.first;
    bloc.add(const FavoritesStarted());
    await restored;
    expect(bloc.state.status, FavoritesStatus.ready);
    return bloc;
  }

  setUp(() async {
    final directory = await Directory.systemTemp.createTemp(
      'shoplite_favorites_',
    );
    addTearDown(() async {
      await Hive.close();
      await directory.delete(recursive: true);
    });
    Hive.init(directory.path);
    await openFavorites();
  });

  test(
    'reopening Hive restores all product fields in insertion order',
    () async {
      final first = Product(
        id: 1,
        title: 'Football',
        description: 'Size 5',
        category: 'sports',
        price: 250000,
        rating: 4.5,
        stock: 3,
        thumbnail: 'https://example.invalid/thumbnail.jpg',
        imageUrls: const ['https://example.invalid/football.jpg'],
        brand: 'ShopLite',
      );
      final second = catalogProduct(id: 2, title: 'Lamp', price: 120000);

      expect(await repository.loadFavorites(), isEmpty);
      await repository.saveFavorites([first, second]);
      expect(box.keys, ['snapshot']);
      await box.close();
      await openFavorites();
      final restored = await restoreFavorites();
      expect(restored.state.items.map((item) => item.id), [
        first.id,
        second.id,
      ]);
      final saved = restored.state.items.first;
      expect(saved.title, first.title);
      expect(saved.description, first.description);
      expect(saved.category, first.category);
      expect(saved.price, first.price);
      expect(saved.rating, first.rating);
      expect(saved.stock, first.stock);
      expect(saved.thumbnail, first.thumbnail);
      expect(saved.imageUrls, first.imageUrls);
      expect(saved.brand, first.brand);
      expect(restored.state.items.last.brand, isNull);
    },
  );

  for (final (name, snapshot) in <(String, Object)>[
    ('non-string value', 123),
    ('malformed JSON', '{bad'),
    ('unsupported schema', '{"schemaVersion":2,"items":[]}'),
    (
      'invalid product beside a valid product',
      jsonEncode({
        'schemaVersion': 1,
        'items': [
          FavoriteProductDto.fromEntity(catalogProduct()).toJson(),
          {
            ...FavoriteProductDto.fromEntity(catalogProduct(id: 2)).toJson(),
            'imageUrls': [1],
          },
        ],
      }),
    ),
  ]) {
    test('clears a corrupt snapshot with $name', () async {
      await box.put('snapshot', snapshot);
      final restored = await restoreFavorites();
      expect(restored.state.items, isEmpty);
      expect(box.containsKey('snapshot'), isFalse);
    });
  }

  test(
    'rapid toggles restore the final visible favorites on reopening',
    () async {
      final product = catalogProduct();
      final bloc = await restoreFavorites();
      final changes = bloc.stream
          .map((state) => state.isFavorite(product.id))
          .take(11)
          .toList();

      for (var tap = 0; tap < 11; tap++) {
        bloc.add(FavoriteToggled(product));
      }

      expect(await changes, List.generate(11, (tap) => tap.isEven));
      await box.flush();
      await box.close();
      await openFavorites();
      final restored = await restoreFavorites();
      expect(
        restored.state.items.map((item) => item.id),
        bloc.state.items.map((item) => item.id),
      );
    },
  );
}
