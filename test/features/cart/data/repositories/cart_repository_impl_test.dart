import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:shoplite/features/cart/data/datasources/cart_local_data_source.dart';
import 'package:shoplite/features/cart/data/repositories/cart_repository_impl.dart';
import 'package:shoplite/features/cart/domain/entities/cart_item.dart';
import 'package:shoplite/features/cart/domain/repositories/cart_repository.dart';

void main() {
  const boxName = CartLocalDataSource.boxName;
  const snapshotKey = 'snapshot';
  late Box<String> box;

  CartRepository repository() => CartRepositoryImpl(CartLocalDataSource(box));

  setUp(() async {
    final directory = await Directory.systemTemp.createTemp('shoplite_cart_');
    addTearDown(() async {
      await Hive.close();
      await directory.delete(recursive: true);
    });
    Hive.init(directory.path);
    box = await Hive.openBox<String>(boxName);
  });

  test('a missing snapshot loads an empty cart', () async {
    expect(await repository().loadCart(), isEmpty);
    expect(box.isEmpty, isTrue);
  });

  test('one versioned snapshot restores items and totals from disk', () async {
    const items = [
      CartItem(
        productId: 4,
        title: 'Bag',
        thumbnail: '',
        unitPriceInHundredths: 999,
        quantity: 3,
        stockLimit: 6,
      ),
      CartItem(
        productId: 9,
        title: 'Lamp',
        thumbnail: '',
        unitPriceInHundredths: 500,
        quantity: 2,
        stockLimit: 2,
      ),
    ];

    await repository().saveCart(items);
    expect(box.keys, [snapshotKey]);
    final snapshot = jsonDecode(box.get(snapshotKey)!);
    expect(snapshot, containsPair('schemaVersion', 1));

    await box.close();
    box = await Hive.openBox<String>(boxName);
    final restored = await repository().loadCart();

    expect(restored.map((item) => item.productId), [4, 9]);
    expect(restored.map((item) => item.quantity), [3, 2]);
    expect(restored.map((item) => item.stockLimit), [6, 2]);
    expect(restored.map((item) => item.lineTotalInHundredths), [2997, 1000]);

    await repository().saveCart(const []);
    await box.close();
    box = await Hive.openBox<String>(boxName);

    expect(await repository().loadCart(), isEmpty);
    expect(box.keys, [snapshotKey]);
  });

  const corruptSnapshots = {
    'malformed JSON': '{broken',
    'wrong shape': '{"schemaVersion":1,"items":{}}',
    'malformed item': '{"schemaVersion":1,"items":[{}]}',
    'unsupported schema': '{"schemaVersion":2,"items":[]}',
  };
  for (final entry in corruptSnapshots.entries) {
    test('deletes a snapshot with ${entry.key} and returns empty', () async {
      await box.put(snapshotKey, entry.value);
      await box.put('other', 'preserved');

      expect(await repository().loadCart(), isEmpty);

      await box.close();
      box = await Hive.openBox<String>(boxName);
      expect(box.containsKey(snapshotKey), isFalse);
      expect(box.get('other'), 'preserved');
    });
  }
}
