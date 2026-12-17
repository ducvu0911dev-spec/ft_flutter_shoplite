import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/features/checkout/data/datasources/order_remote_data_source.dart';
import 'package:shoplite/features/checkout/data/models/order_confirmation_dto.dart';
import 'package:shoplite/features/checkout/data/repositories/order_repository_impl.dart';
import 'package:shoplite/features/checkout/domain/entities/place_order_request.dart';
import 'package:shoplite/features/checkout/domain/entities/shipping_details.dart';

void main() {
  const items = [
    OrderItem(productId: 7001, quantity: 3),
    OrderItem(productId: 7002, quantity: 1),
  ];
  const shipping = ShippingDetails(
    fullName: 'Alex Nguyen',
    phone: '0123456789',
    address: '100 Example Street',
    city: 'Example City',
  );
  final request = PlaceOrderRequest(
    userId: 14,
    items: items,
    shipping: shipping,
    totalInHundredths: 3497,
  );

  OrderRepositoryImpl repositoryWithResponse(
    ResponseBody Function(RequestOptions options) respond,
  ) {
    final dio = Dio(BaseOptions(baseUrl: 'http://example.invalid/api/v1/'));
    dio.httpClientAdapter = _OrderTestAdapter(respond);
    addTearDown(() => dio.close(force: true));
    return OrderRepositoryImpl(remoteDataSource: OrderRemoteDataSource(dio));
  }

  test('the submitted items are an immutable snapshot', () {
    final original = [...items];
    final snapshot = PlaceOrderRequest(
      userId: request.userId,
      items: original,
      shipping: shipping,
      totalInHundredths: request.totalInHundredths,
    );

    original.clear();

    expect(snapshot.items, items);
    expect(snapshot.items.clear, throwsUnsupportedError);
  });

  test('confirmation DTO uses the response ID and the submitted cart', () {
    final dto = OrderConfirmationDto.fromJson({
      'id': 91,
      'total': 87,
      'totalQuantity': 1,
    });
    final confirmation = dto.toEntity(request);

    expect(confirmation.orderId, 91);
    expect(confirmation.itemCount, 4);
    expect(confirmation.totalInHundredths, 3497);
    expect(confirmation.total, 34.97);
    expect(confirmation.shippingName, shipping.fullName);
  });

  test('checkout posts only the user and products', () async {
    var requests = 0;
    final repository = repositoryWithResponse((options) {
      requests++;
      expect(options.method, 'POST');
      expect(options.uri.path, '/api/v1/carts/add');
      expect(options.data, {
        'userId': 14,
        'products': [
          {'id': 7001, 'quantity': 3},
          {'id': 7002, 'quantity': 1},
        ],
      });
      return _jsonResponse({'id': 91}, 201);
    });

    final confirmation = await repository.placeOrder(request);

    expect(requests, 1);
    expect(confirmation.orderId, 91);
    expect(confirmation.itemCount, 4);
    expect(confirmation.total, 34.97);
    expect(confirmation.shippingName, shipping.fullName);
  });

  for (final response in <Object?>[
    null,
    [],
    {},
    {'id': '91'},
    {'id': 0},
  ]) {
    test('invalid order response $response becomes ParseFailure', () async {
      final repository = repositoryWithResponse(
        (_) => _jsonResponse(response, 201),
      );
      await expectLater(
        repository.placeOrder(request),
        throwsA(isA<ParseFailure>()),
      );
    });
  }

  test('HTTP 503 becomes a recoverable ServerFailure', () async {
    final repository = repositoryWithResponse((_) => _jsonResponse({}, 503));
    await expectLater(
      repository.placeOrder(request),
      throwsA(
        isA<ServerFailure>()
            .having((failure) => failure.statusCode, 'statusCode', 503)
            .having((failure) => failure.isRecoverable, 'isRecoverable', true),
      ),
    );
  });

  for (final (errorType, matcher) in [
    (DioExceptionType.connectionError, isA<NetworkFailure>()),
    (DioExceptionType.receiveTimeout, isA<TimeoutFailure>()),
  ]) {
    test('${errorType.name} becomes a recoverable checkout failure', () async {
      final repository = repositoryWithResponse(
        (options) =>
            throw DioException(requestOptions: options, type: errorType),
      );
      await expectLater(repository.placeOrder(request), throwsA(matcher));
    });
  }
}

ResponseBody _jsonResponse(Object? data, int statusCode) =>
    ResponseBody.fromString(
      jsonEncode(data),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

final class _OrderTestAdapter implements HttpClientAdapter {
  _OrderTestAdapter(this._respond);

  final ResponseBody Function(RequestOptions options) _respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => _respond(options);

  @override
  void close({bool force = false}) {}
}
