import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:shoplite/features/products/data/datasources/product_local_data_source.dart';

Future<Box<Object>> openTestProductCache() async {
  final directory = await Directory.systemTemp.createTemp('shoplite-products-');
  addTearDown(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });
  return Hive.openBox<Object>(
    ProductLocalDataSource.boxName,
    path: directory.path,
  );
}
