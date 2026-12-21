import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/core/network/base_remote_data_source.dart';

class _Source extends BaseRemoteDataSource {}

void main() {
  test('maps an asynchronous timeout to TimeoutFailure', () async {
    // Arrange.
    final source = _Source();

    // Act.
    final result = source.guard<void>(
      () async => throw TimeoutException('fixture'),
    );

    // Assert.
    await expectLater(result, throwsA(isA<TimeoutFailure>()));
  });

  test('maps a Dio receive timeout to TimeoutFailure', () async {
    // Arrange.
    final source = _Source();
    final error = DioException(
      requestOptions: RequestOptions(path: 'products'),
      type: DioExceptionType.receiveTimeout,
    );

    // Act.
    final result = source.guard<void>(() async => throw error);

    // Assert.
    await expectLater(result, throwsA(isA<TimeoutFailure>()));
  });

  test('maps HTTP 500 to ServerFailure with the original status', () async {
    // Arrange.
    final source = _Source();
    final request = RequestOptions(path: 'products');
    final error = DioException(
      requestOptions: request,
      type: DioExceptionType.badResponse,
      response: Response<Object?>(requestOptions: request, statusCode: 500),
    );

    // Act.
    final result = source.guard<void>(() async => throw error);

    // Assert.
    await expectLater(
      result,
      throwsA(
        isA<ServerFailure>().having(
          (failure) => failure.statusCode,
          'statusCode',
          500,
        ),
      ),
    );
  });
}
