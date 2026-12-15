import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/app_dependencies.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/core/network/dio_client.dart';
import 'package:shoplite/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:shoplite/features/products/data/datasources/product_remote_data_source.dart';
import 'package:shoplite/features/products/data/repositories/product_repository_impl.dart';

final class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);
  final FutureOr<ResponseBody> Function(RequestOptions) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => respond(options);

  @override
  void close({bool force = false}) {}
}

final class _AnonymousLocal extends AuthLocalDataSource {
  @override
  Future<String?> readToken() async => null;
}

Map<String, dynamic> _page() =>
    jsonDecode(
          File('test/fixtures/products/product_page.json').readAsStringSync(),
        )
        as Map<String, dynamic>;

ResponseBody _json(Object? value, [int status = 200]) =>
    ResponseBody.fromString(
      jsonEncode(value),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

void main() {
  ProductRepositoryImpl repository(
    FutureOr<ResponseBody> Function(RequestOptions) respond,
  ) {
    final dio = DioClient(tokenProvider: () => null).dio;
    dio.httpClientAdapter = _Adapter(respond);
    addTearDown(() => dio.close(force: true));
    return ProductRepositoryImpl(
      remoteDataSource: ProductRemoteDataSource(dio),
    );
  }

  test('list translates skip to offset and preserves API prefix', () async {
    final repo = repository((options) {
      expect(options.path, 'products');
      expect(options.uri.path, '/api/v1/products');
      expect(options.queryParameters, {'limit': 1, 'offset': 3});
      return _json(_page()..['offset'] = 3);
    });
    final result = await repo.getProducts(limit: 1, skip: 3);
    expect(result.skip, 3);
    expect(result.items.single.price, 250000);
  });

  test(
    'detail decodes a single product object without a collection envelope',
    () async {
      final repo = repository((options) {
        expect(options.uri.path, '/api/v1/products/7001');
        expect(options.queryParameters, isEmpty);
        return _json((_page()['items'] as List).single);
      });
      final product = await repo.getProductById(7001);
      expect(product.id, 7001);
      expect(product.price, 250000);
    },
  );

  test('detail preserves the 404 status and backend error code', () async {
    final repo = repository(
      (options) => _json({
        'error': {'code': 'PRODUCT_NOT_FOUND', 'message': 'Product not found.'},
      }, 404),
    );
    await expectLater(
      repo.getProductById(99999),
      throwsA(
        isA<ServerFailure>()
            .having((failure) => failure.statusCode, 'status', 404)
            .having((failure) => failure.code, 'code', 'PRODUCT_NOT_FOUND'),
      ),
    );
  });

  test('empty query/category select list with defaults', () async {
    var calls = 0;
    final repo = repository((options) {
      calls++;
      expect(options.path, 'products');
      expect(options.queryParameters, {'limit': 20, 'offset': 0});
      return _json(_page());
    });
    await repo.getProducts(query: '  ', category: '\t');
    await repo.getProducts();
    expect(calls, 2);
  });

  test('search trims query and encodes literal reserved characters', () async {
    final repo = repository((options) {
      expect(options.path, 'products/search');
      expect(options.queryParameters, {
        'limit': 2,
        'offset': 4,
        'q': 'lamp & %_?',
      });
      expect(options.uri.queryParameters['q'], 'lamp & %_?');
      return _json(_page());
    });
    await repo.getProducts(limit: 2, skip: 4, query: '  lamp & %_?  ');
  });

  test(
    'category trims slug and uses category endpoint without query',
    () async {
      final repo = repository((options) {
        expect(options.path, 'products/category/home-decoration');
        expect(options.queryParameters, {'limit': 1, 'offset': 1});
        return _json(_page());
      });
      await repo.getProducts(
        limit: 1,
        skip: 1,
        query: ' ',
        category: ' home-decoration ',
      );
    },
  );

  test('category path values cannot inject path or query segments', () async {
    final repo = repository((options) {
      expect(options.path, 'products/category/a%2Fb%3Fx%3D1');
      expect(options.uri.queryParameters, {'limit': '20', 'offset': '0'});
      return _json(_page());
    });
    await repo.getProducts(category: 'a/b?x=1');
  });

  test(
    'search wins and local filtering preserves server page metadata',
    () async {
      var calls = 0;
      final json = _page();
      final lamp = (json['items'] as List).single as Map<String, dynamic>;
      json['items'] = [
        lamp,
        {...lamp, 'id': 7003, 'category': 'smartphones'},
      ];
      json.addAll({'total': 8, 'offset': 2, 'limit': 2});
      final repo = repository((options) {
        calls++;
        expect(options.path, 'products/search');
        expect(options.queryParameters, {'limit': 2, 'offset': 2, 'q': 'lamp'});
        return _json(json);
      });
      final page = await repo.getProducts(
        limit: 2,
        skip: 2,
        query: ' lamp ',
        category: ' home-decoration ',
      );
      expect(calls, 1);
      expect(page.items.single.id, 7001);
      expect(page.total, 8);
      expect(page.skip, 2);
      expect(page.limit, 2);
      expect(page.hasMore, isTrue);
    },
  );

  test(
    'local filtering can empty the final search page and pagination still ends',
    () async {
      final repo = repository((_) => _json(_page()..['offset'] = 1));
      final page = await repo.getProducts(
        query: 'lamp',
        category: 'smartphones',
        limit: 1,
        skip: 1,
      );
      expect(page.items, isEmpty);
      expect(page.total, 2);
      expect(page.skip, 1);
      expect(page.limit, 1);
      expect(page.hasMore, isFalse);
    },
  );

  test(
    'categories consume object array without pagination parameters',
    () async {
      final json = jsonDecode(
        File('test/fixtures/products/categories.json').readAsStringSync(),
      );
      final repo = repository((options) {
        expect(options.path, 'categories');
        expect(options.queryParameters, isEmpty);
        return _json(json);
      });
      final categories = await repo.getCategories();
      expect(categories.first.slug, 'home-decoration');
      expect(categories.first.displayName, 'Home Decoration');
      expect(categories, hasLength(3));
      expect(() => categories.clear(), throwsUnsupportedError);
    },
  );

  test('empty products and categories are successful results', () async {
    final repo = repository(
      (options) => _json(
        options.path == 'categories'
            ? []
            : (_page()
                ..['items'] = []
                ..['total'] = 0),
      ),
    );
    expect((await repo.getProducts()).items, isEmpty);
    expect(await repo.getCategories(), isEmpty);
  });

  test('malformed product responses never escape as raw exceptions', () async {
    for (final body in [
      null,
      [],
      {'items': 'bad'},
      {
        ..._page(),
        'items': [{}],
      },
      {
        ..._page(),
        'items': [
          {...(_page()['items'] as List).single, 'price_minor': 1.5},
        ],
      },
    ]) {
      final repo = repository((_) => _json(body));
      await expectLater(repo.getProducts(), throwsA(isA<ParseFailure>()));
    }
  });

  test(
    'non-list, string categories and malformed objects are ParseFailure',
    () async {
      for (final body in [
        null,
        {},
        ['sports'],
        [{}],
        [
          {'slug': 'sports', 'name': 3},
        ],
      ]) {
        final repo = repository((_) => _json(body));
        await expectLater(repo.getCategories(), throwsA(isA<ParseFailure>()));
      }
    },
  );

  for (final type in [
    DioExceptionType.connectionError,
    DioExceptionType.connectionTimeout,
    DioExceptionType.sendTimeout,
    DioExceptionType.receiveTimeout,
  ]) {
    test('$type maps at every remote operation', () async {
      final repo = repository(
        (options) => throw DioException(requestOptions: options, type: type),
      );
      final matcher = type == DioExceptionType.connectionError
          ? isA<NetworkFailure>()
          : isA<TimeoutFailure>();
      await expectLater(repo.getProducts(), throwsA(matcher));
      await expectLater(repo.getProducts(query: 'lamp'), throwsA(matcher));
      await expectLater(repo.getProducts(category: 'sports'), throwsA(matcher));
      await expectLater(repo.getCategories(), throwsA(matcher));
    });
  }

  test('404 category preserves status and backend error code', () async {
    final repo = repository(
      (_) => _json({
        'error': {'code': 'CATEGORY_NOT_FOUND', 'message': 'ignored'},
      }, 404),
    );
    await expectLater(
      repo.getProducts(category: 'missing'),
      throwsA(
        isA<ServerFailure>()
            .having((f) => f.statusCode, 'status', 404)
            .having((f) => f.code, 'code', 'CATEGORY_NOT_FOUND'),
      ),
    );
  });

  test('invalid pagination retains backend validation failure', () async {
    final repo = repository((options) {
      expect(options.queryParameters, {'limit': 0, 'offset': -1});
      return _json({
        'error': {'code': 'VALIDATION_ERROR'},
      }, 422);
    });
    await expectLater(
      repo.getProducts(limit: 0, skip: -1),
      throwsA(isA<ServerFailure>().having((f) => f.statusCode, 'status', 422)),
    );
  });

  test(
    'composition root exposes repository and reuses its configured client',
    () async {
      final dependencies = AppDependencies.create(
        localDataSource: _AnonymousLocal(),
      );
      addTearDown(dependencies.dispose);
      var calls = 0;
      dependencies.networkClient.dio.httpClientAdapter = _Adapter((options) {
        calls++;
        return _json(_page());
      });
      expect(calls, 0);
      final page = await dependencies.productRepository.getProducts();
      expect(calls, 1);
      expect(page.items.single.id, 7001);
    },
  );
}
