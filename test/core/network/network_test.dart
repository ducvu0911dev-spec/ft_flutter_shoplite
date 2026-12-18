import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/core/network/api_config.dart';
import 'package:shoplite/core/network/base_remote_data_source.dart';
import 'package:shoplite/core/network/dio_client.dart';
import 'package:shoplite/core/network/fault_injection_interceptor.dart';
import 'package:shoplite/core/network/safe_logging_interceptor.dart';

class _Remote extends BaseRemoteDataSource {}

class _Adapter implements HttpClientAdapter {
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

void main() {
  final remote = _Remote();
  final request = RequestOptions(path: '/test');

  Dio mockDio(FutureOr<ResponseBody> Function(RequestOptions) respond) {
    final dio = DioClient(tokenProvider: () => null).dio;
    dio.httpClientAdapter = _Adapter(respond);
    addTearDown(() => dio.close(force: true));
    return dio;
  }

  test('client uses central configuration and JSON headers', () {
    final dio = DioClient(tokenProvider: () => null).dio;
    addTearDown(() => dio.close(force: true));
    expect(dio.options.baseUrl, ApiConfig.baseUrl);
    expect(dio.options.connectTimeout, ApiConfig.connectTimeout);
    expect(dio.options.sendTimeout, ApiConfig.sendTimeout);
    expect(dio.options.receiveTimeout, ApiConfig.receiveTimeout);
    expect(dio.options.headers['Accept'], 'application/json');
    expect(dio.options.headers['Content-Type'], 'application/json');
    expect(
      dio.interceptors.whereType<SafeLoggingInterceptor>().length,
      kDebugMode ? 1 : 0,
    );
  });

  test('guard returns the parsed result of a successful HTTP call', () async {
    final dio = mockDio(
      (_) => ResponseBody.fromString(
        '{"value":42}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      ),
    );
    expect(
      await remote.guard(() async {
        final response = await dio.get<Map<String, dynamic>>('/test');
        return response.data!['value'] as int;
      }),
      42,
    );
  });

  test(
    'debug faults use the normal mapping without sending requests',
    () async {
      var sentRequests = 0;
      final dio = mockDio((_) {
        sentRequests++;
        return ResponseBody.fromString('{}', 200);
      });
      final faults = dio.interceptors
          .whereType<FaultInjectionInterceptor>()
          .single;
      expect(faults.mode, FaultInjectionMode.none);

      const modeFailures = {
        FaultInjectionMode.offline: NetworkFailure(),
        FaultInjectionMode.timeout: TimeoutFailure(),
        FaultInjectionMode.http404: ServerFailure(404),
        FaultInjectionMode.http500: ServerFailure(500),
        FaultInjectionMode.malformedJson: ParseFailure(),
      };
      for (final MapEntry(:key, :value) in modeFailures.entries) {
        faults.mode = key;
        await expectLater(
          remote.guard(() => dio.get<Object?>('test')),
          throwsA(
            predicate<AppFailure>(
              (failure) =>
                  failure.runtimeType == value.runtimeType &&
                  failure.isRecoverable == value.isRecoverable &&
                  (failure is! ServerFailure ||
                      failure.statusCode ==
                          (value as ServerFailure).statusCode),
              '${key.name} maps to ${value.runtimeType}',
            ),
          ),
        );
      }
      expect(sentRequests, 0);

      faults.mode = FaultInjectionMode.none;
      expect(
        (await remote.guard(() => dio.get<Object?>('test'))).statusCode,
        200,
      );
      expect(sentRequests, 1);
    },
  );

  for (final type in DioExceptionType.values) {
    test('guard maps Dio ${type.name} without leaking it', () async {
      final error = DioException(
        requestOptions: request,
        type: type,
        response: type == DioExceptionType.badResponse
            ? Response<dynamic>(requestOptions: request, statusCode: 503)
            : null,
      );
      final Matcher expected = switch (type) {
        DioExceptionType.connectionError => isA<NetworkFailure>(),
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout ||
        DioExceptionType.transformTimeout => isA<TimeoutFailure>(),
        DioExceptionType.badResponse => isA<ServerFailure>().having(
          (f) => f.statusCode,
          'statusCode',
          503,
        ),
        _ => isA<UnknownFailure>(),
      };
      await expectLater(
        remote.guard(() async => throw error),
        throwsA(expected),
      );
    });
  }

  test('HTTP 404 maps to a nonrecoverable ServerFailure', () async {
    final dio = mockDio((_) => ResponseBody.fromString('{}', 404));
    await expectLater(
      remote.guard(() => dio.get<dynamic>('/missing')),
      throwsA(
        isA<ServerFailure>()
            .having((f) => f.statusCode, 'status', 404)
            .having((f) => f.isRecoverable, 'recoverable', false),
      ),
    );
  });

  test('malformed HTTP JSON maps to ParseFailure', () async {
    final dio = mockDio(
      (_) => ResponseBody.fromString(
        '{invalid',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      ),
    );
    await expectLater(
      remote.guard(() => dio.get<dynamic>('/test')),
      throwsA(isA<ParseFailure>()),
    );
  });

  test('guard maps parsing, timeout, and unexpected exceptions', () async {
    for (final error in [const FormatException(), TypeError()]) {
      await expectLater(
        remote.guard(() async => throw error),
        throwsA(isA<ParseFailure>()),
      );
      await expectLater(
        remote.guard(
          () async => throw DioException(requestOptions: request, error: error),
        ),
        throwsA(isA<ParseFailure>()),
      );
    }
    await expectLater(
      remote.guard(() async => throw TimeoutException('test')),
      throwsA(isA<TimeoutFailure>()),
    );
    await expectLater(
      remote.guard(() async => throw StateError('test')),
      throwsA(isA<UnknownFailure>()),
    );
    await expectLater(
      remote.guard(
        () async => throw DioException(
          requestOptions: request,
          type: DioExceptionType.badResponse,
        ),
      ),
      throwsA(isA<UnknownFailure>()),
    );
  });

  test('guard preserves an existing failure', () async {
    const failure = NetworkFailure();
    await expectLater(
      remote.guard(() async => throw failure),
      throwsA(same(failure)),
    );
  });

  test('auth reads sync/async tokens afresh and omits null tokens', () async {
    String? currentToken;
    final dio = DioClient(tokenProvider: () async => currentToken).dio;
    addTearDown(() => dio.close(force: true));
    final seen = <Object?>[];
    dio.httpClientAdapter = _Adapter((options) {
      seen.add(options.headers['Authorization']);
      return ResponseBody.fromString('{}', 200);
    });
    await dio.get<dynamic>('/test');
    currentToken = 'test-only-placeholder';
    await dio.get<dynamic>('/test');
    currentToken = null;
    await dio.get<dynamic>('/test');
    expect(seen, [null, 'Bearer test-only-placeholder', null]);

    final defaultDio = mockDio((options) {
      expect(options.headers.containsKey('Authorization'), false);
      return ResponseBody.fromString('{}', 200);
    });
    await defaultDio.get<dynamic>('/test');

    final syncDio = DioClient(tokenProvider: () => 'test-only-placeholder').dio;
    addTearDown(() => syncDio.close(force: true));
    syncDio.httpClientAdapter = _Adapter((options) {
      final keys = options.headers.keys.where(
        (key) => key.toLowerCase() == 'authorization',
      );
      expect(keys, ['Authorization']);
      expect(options.headers['Authorization'], 'Bearer test-only-placeholder');
      return ResponseBody.fromString('{}', 200);
    });
    await syncDio.get<dynamic>(
      '/test',
      options: Options(headers: {'authorization': 'old-placeholder'}),
    );
  });

  test('token provider failure completes and maps through guard', () async {
    final dio = DioClient(
      tokenProvider: () async => throw StateError('test'),
    ).dio;
    addTearDown(() => dio.close(force: true));
    await expectLater(
      remote.guard(() => dio.get<dynamic>('/test')),
      throwsA(isA<UnknownFailure>()),
    );
  });

  for (final enabled in [true, false]) {
    test(
      'logging enabled=$enabled omits all sensitive request/response data',
      () async {
        final output = <String>[];
        final dio = mockDio(
          (options) =>
              ResponseBody.fromString('{"password":"response-secret"}', 200),
        );
        dio.interceptors.clear();
        dio.interceptors.add(
          SafeLoggingInterceptor(enabled: enabled, log: output.add),
        );
        const headers = {'Authorization': 'Bearer header-secret'};
        await dio.post<dynamic>(
          '/test?password=query-secret',
          data: {
            'nested': [
              {'PASSWORD': 'body-secret'},
            ],
          },
          options: Options(headers: headers),
        );
        await dio.post<dynamic>(
          '/test',
          data: jsonEncode({'password': 'encoded-secret'}),
        );
        await dio.post<dynamic>(
          '/test',
          data: FormData.fromMap({'password': 'form-secret'}),
        );
        dio.httpClientAdapter = _Adapter(
          (options) => throw DioException(
            requestOptions: options,
            message: 'exception-secret',
            response: Response<dynamic>(
              requestOptions: options,
              statusCode: 500,
              data: {'password': 'error-secret'},
            ),
          ),
        );
        await expectLater(
          dio.get<dynamic>('/test'),
          throwsA(isA<DioException>()),
        );
        if (enabled && kDebugMode) {
          expect(output, contains('HTTP request POST'));
          expect(output, contains('HTTP response 200'));
          expect(output, contains('HTTP error unknown status=500'));
          expect(output.join(), isNot(contains('secret')));
          expect(output.join().toLowerCase(), isNot(contains('password')));
          expect(output.join().toLowerCase(), isNot(contains('authorization')));
        } else {
          expect(output, isEmpty);
        }
      },
    );
  }

  test('guard preserves status/code without exposing backend messages', () async {
    final dio = mockDio(
      (_) => ResponseBody.fromString(
        '{"error":{"code":"VALIDATION_ERROR","message":"private-backend-detail"}}',
        422,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      ),
    );
    await expectLater(
      remote.guard(() => dio.get<dynamic>('invalid')),
      throwsA(
        isA<ServerFailure>()
            .having((f) => f.statusCode, 'status', 422)
            .having((f) => f.code, 'code', 'VALIDATION_ERROR')
            .having(
              (f) => f.message,
              'safe message',
              isNot(contains('private-backend-detail')),
            )
            .having((f) => f.isRecoverable, 'recoverable', false),
      ),
    );
  });

  test(
    'malformed error envelopes preserve HTTP failure without a code',
    () async {
      for (final payload in [
        null,
        'not-json',
        <String, dynamic>{'error': null},
        {
          'error': {'code': 123},
        },
      ]) {
        await expectLater(
          remote.guard(
            () async => throw DioException(
              requestOptions: request,
              type: DioExceptionType.badResponse,
              response: Response<dynamic>(
                requestOptions: request,
                statusCode: 500,
                data: payload,
              ),
            ),
          ),
          throwsA(isA<ServerFailure>().having((f) => f.code, 'code', isNull)),
        );
      }
    },
  );
}
