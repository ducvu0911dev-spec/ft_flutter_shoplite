import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shoplite/app_dependencies.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:shoplite/features/auth/data/models/login_response_dto.dart';
import 'package:shoplite/features/products/data/datasources/product_local_data_source.dart';

import '../../support/auth_fixtures.dart';

class _MockProductCache extends Mock implements ProductLocalDataSource {}

class _UnavailableStorage extends FlutterSecureStorage {
  const _UnavailableStorage();

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => throw PlatformException(code: 'storage-unavailable');

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => throw PlatformException(code: 'storage-unavailable');

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => throw PlatformException(code: 'storage-unavailable');
}

class _PartialWriteStorage extends FlutterSecureStorage {
  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    await super.write(key: key, value: value);
    throw PlatformException(code: 'failed-after-write');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const storage = FlutterSecureStorage();
  late _MockProductCache productCache;

  AppDependencies dependencies({AuthLocalDataSource? local}) {
    final deps = AppDependencies.create(
      localDataSource: local ?? const AuthLocalDataSource(storage: storage),
      productLocalDataSource: productCache,
    );
    addTearDown(deps.dispose);
    return deps;
  }

  ResponseBody success() => ResponseBody.fromString(
    jsonEncode(loginFixture()),
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    productCache = _MockProductCache();
    addTearDown(() => verifyZeroInteractions(productCache));
  });

  test(
    'login persists user/token, injects bearer, and logout removes both',
    () async {
      final deps = dependencies();
      final auth = deps.authRepository;
      expect(await auth.restoreSession(), isNull);
      final local = const AuthLocalDataSource(storage: storage);
      expect(await local.readToken(), isNull);
      var requests = 0;
      deps.networkClient.dio.httpClientAdapter = AuthTestAdapter((options) {
        if (requests++ == 0) {
          expect(options.path, 'auth/login');
          expect(options.uri.path, '/api/v1/auth/login');
          expect(options.method, 'POST');
          expect(options.data, {
            'email': 'test@example.invalid',
            'password': ' Test Password ',
          });
          expect(options.headers.containsKey('Authorization'), false);
        } else {
          expect(options.headers['Authorization'], 'Bearer test-only-token');
        }
        return success();
      });
      final user = await auth.login('test@example.invalid', ' Test Password ');
      expect(user.accessToken, loginFixture()['access_token']);
      expect(await local.readToken(), user.accessToken);
      final contents = await storage.readAll();
      expect(contents.length, 1);
      final saved = jsonDecode(contents.values.single) as Map<String, dynamic>;
      expect(saved, loginFixture());
      expect(saved.containsKey('password'), false);
      await deps.networkClient.dio.get<dynamic>('/test-only-protected');
      expect(requests, 2);

      // Reconstruct the composition root to simulate loss of all in-memory state.
      final restarted = dependencies();
      restarted.networkClient.dio.httpClientAdapter = AuthTestAdapter((_) {
        fail('restoreSession/logout must never call the network');
      });
      final restored = await restarted.authRepository.restoreSession();
      expect(restored?.id, user.id);
      expect(restored?.username, user.username);
      expect(restored?.email, user.email);
      expect(restored?.accessToken, user.accessToken);
      await storage.write(key: 'unrelated', value: 'keep');
      await restarted.authRepository.logout();
      expect(await restarted.authRepository.restoreSession(), isNull);
      expect(await local.readToken(), isNull);
      expect(await storage.read(key: 'unrelated'), 'keep');
      deps.networkClient.dio.httpClientAdapter = AuthTestAdapter((options) {
        expect(options.headers.containsKey('Authorization'), false);
        return success();
      });
      await deps.networkClient.dio.get<dynamic>('/test-only-protected');
    },
  );

  for (final status in [400, 401, 404, 503]) {
    test('HTTP $status maps only login 400 to invalid credentials', () async {
      final deps = dependencies();
      deps.networkClient.dio.httpClientAdapter = AuthTestAdapter(
        (_) => ResponseBody.fromString(
          jsonEncode({
            'error': {
              'code': status == 400 ? 'INVALID_CREDENTIALS' : 'OTHER_ERROR',
              'message': 'Do not use English messages for matching',
            },
          }),
          status,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        ),
      );
      await expectLater(
        deps.authRepository.login('test@example.invalid', 'test-password'),
        throwsA(
          status == 400
              ? isA<InvalidCredentialsFailure>()
              : isA<ServerFailure>().having(
                  (f) => f.statusCode,
                  'status',
                  status,
                ),
        ),
      );
      expect(await deps.authRepository.restoreSession(), isNull);
    });
  }

  for (final type in [
    DioExceptionType.connectionError,
    DioExceptionType.connectionTimeout,
    DioExceptionType.sendTimeout,
    DioExceptionType.receiveTimeout,
  ]) {
    test('${type.name} remains an app failure', () async {
      final deps = dependencies();
      deps.networkClient.dio.httpClientAdapter = AuthTestAdapter((options) {
        throw DioException(requestOptions: options, type: type);
      });
      await expectLater(
        deps.authRepository.login('test@example.invalid', 'test-password'),
        throwsA(
          type == DioExceptionType.connectionError
              ? isA<NetworkFailure>()
              : isA<TimeoutFailure>(),
        ),
      );
      expect(await storage.readAll(), isEmpty);
    });
  }

  test('invalid login payloads map to ParseFailure without saving', () async {
    final deps = dependencies();
    for (final body in [
      '{invalid',
      'null',
      '{}',
      '[]',
      jsonEncode(loginFixture()..['access_token'] = ''),
      jsonEncode(loginFixture()..['expires_in'] = 0),
      jsonEncode(loginFixture()..['token_type'] = 'unsupported'),
    ]) {
      deps.networkClient.dio.httpClientAdapter = AuthTestAdapter(
        (_) => ResponseBody.fromString(
          body,
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        ),
      );
      await expectLater(
        deps.authRepository.login('test@example.invalid', 'test-password'),
        throwsA(isA<ParseFailure>()),
      );
      expect(await storage.readAll(), isEmpty);
    }
  });

  test('failed login leaves a previously saved session intact', () async {
    const local = AuthLocalDataSource(storage: storage);
    await local.saveSession(LoginResponseDto.fromJson(loginFixture()));
    final deps = dependencies(local: local);
    deps.networkClient.dio.httpClientAdapter = AuthTestAdapter(
      (_) => ResponseBody.fromString(
        jsonEncode({
          'error': {'code': 'INVALID_CREDENTIALS'},
        }),
        400,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      ),
    );
    await expectLater(
      deps.authRepository.login('test@example.invalid', 'test-password'),
      throwsA(isA<InvalidCredentialsFailure>()),
    );
    expect(
      (await deps.authRepository.restoreSession())?.accessToken,
      'test-only-token',
    );
  });

  test(
    'storage failures map to UnknownFailure for every repository operation',
    () async {
      final deps = dependencies(
        local: const AuthLocalDataSource(storage: _UnavailableStorage()),
      );
      // Test save failure independently of the token provider's initial read.
      deps.networkClient.dio.interceptors.clear();
      deps.networkClient.dio.httpClientAdapter = AuthTestAdapter(
        (_) => success(),
      );
      await expectLater(
        deps.authRepository.login('test@example.invalid', 'test-password'),
        throwsA(isA<UnknownFailure>()),
      );
      await expectLater(
        deps.authRepository.restoreSession(),
        throwsA(isA<UnknownFailure>()),
      );
      await expectLater(
        deps.authRepository.logout(),
        throwsA(isA<UnknownFailure>()),
      );
    },
  );

  test(
    'corrupt local sessions throw ParseFailure and cannot provide a token',
    () async {
      const local = AuthLocalDataSource(storage: storage);
      await local.saveSession(LoginResponseDto.fromJson(loginFixture()));
      final key = (await storage.readAll()).keys.single;
      final deps = dependencies(local: local);
      for (final corrupt in [
        '{invalid',
        '[]',
        '{}',
        jsonEncode(loginFixture()..['access_token'] = ' '),
      ]) {
        await storage.write(key: key, value: corrupt);
        await expectLater(
          deps.authRepository.restoreSession(),
          throwsA(isA<ParseFailure>()),
        );
        await expectLater(local.readToken(), throwsA(isA<ParseFailure>()));
      }
      await deps.authRepository.logout();
      expect(await deps.authRepository.restoreSession(), isNull);
    },
  );

  test(
    '400 without INVALID_CREDENTIALS remains a generic server failure',
    () async {
      final deps = dependencies();
      for (final body in [
        '{}',
        '{"error":{"code":"OTHER_ERROR","message":"Username or password is incorrect."}}',
      ]) {
        deps.networkClient.dio.httpClientAdapter = AuthTestAdapter(
          (_) => ResponseBody.fromString(
            body,
            400,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          ),
        );
        await expectLater(
          deps.authRepository.login('test@example.invalid', 'test-password'),
          throwsA(
            isA<ServerFailure>().having((f) => f.statusCode, 'status', 400),
          ),
        );
      }
    },
  );

  test(
    'legacy DummyJSON session is removed and requires a fresh login',
    () async {
      await storage.write(
        key: 'auth_session_v1',
        value: '{"accessToken":"legacy-test-only"}',
      );
      await storage.write(key: 'unrelated', value: 'keep');
      final deps = dependencies();
      deps.networkClient.dio.httpClientAdapter = AuthTestAdapter(
        (_) => fail('Legacy restoration must not contact the backend'),
      );
      expect(await deps.authRepository.restoreSession(), isNull);
      expect(
        await const AuthLocalDataSource(storage: storage).readToken(),
        isNull,
      );
      expect(await storage.readAll(), {'unrelated': 'keep'});
    },
  );

  test('session data written before a storage failure is cleared', () async {
    final local = AuthLocalDataSource(storage: _PartialWriteStorage());
    final deps = dependencies(local: local);
    deps.networkClient.dio.httpClientAdapter = AuthTestAdapter(
      (_) => success(),
    );
    await expectLater(
      deps.authRepository.login('test@example.invalid', 'test-password'),
      throwsA(isA<UnknownFailure>()),
    );
    expect(await storage.readAll(), isEmpty);
    expect(await deps.authRepository.restoreSession(), isNull);
  });
}
