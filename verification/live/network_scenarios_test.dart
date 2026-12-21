import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/core/network/base_remote_data_source.dart';
import 'package:shoplite/core/network/dio_client.dart';
import 'package:shoplite/core/network/api_config.dart';

class _Remote extends BaseRemoteDataSource {}

void main() {
  final remote = _Remote();
  final healthUrl = Uri.parse(
    ApiConfig.baseUrl,
  ).replace(path: '/health').toString();

  Dio client() {
    final dio = DioClient(tokenProvider: () => null).dio;
    addTearDown(() => dio.close(force: true));
    return dio;
  }

  test('live successful call', () async {
    final dio = client();
    final response = await remote.guard(() => dio.get<dynamic>(healthUrl));
    expect(response.statusCode, 200);
    // Only safe metadata is captured for PR evidence.
  });

  test('offline socket simulation (not a device offline check)', () async {
    final dio = client();
    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final http = HttpClient();
        http.connectionFactory = (uri, proxyHost, proxyPort) async {
          throw const SocketException('Network is unreachable');
        };
        return http;
      },
    );
    await expectLater(
      remote.guard(() => dio.get<dynamic>(healthUrl)),
      throwsA(isA<NetworkFailure>()),
    );
  });

  test('very low receive timeout against a delayed local server', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final requests = server.listen((request) {
      // Deliberately never respond; the client must time out.
    });
    addTearDown(() async {
      await server.close(force: true);
      await requests.cancel();
    });
    final dio = client();
    await expectLater(
      remote.guard(
        () => dio.get<dynamic>(
          'http://${server.address.address}:${server.port}/slow',
          options: Options(receiveTimeout: const Duration(milliseconds: 20)),
        ),
      ),
      throwsA(isA<TimeoutFailure>()),
    );
  });

  test('live 404 path', () async {
    final dio = client();
    await expectLater(
      remote.guard(() => dio.get<dynamic>('shop-3-missing-path')),
      throwsA(
        isA<ServerFailure>()
            .having((failure) => failure.statusCode, 'status', 404)
            .having((failure) => failure.isRecoverable, 'recoverable', false),
      ),
    );
  });
}
