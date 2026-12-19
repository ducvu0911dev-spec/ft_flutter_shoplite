import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../core/error/app_error_reporter.dart';
import '../../../../core/error/app_failure.dart';
import '../models/login_response_dto.dart';

class AuthLocalDataSource {
  const AuthLocalDataSource({
    FlutterSecureStorage storage = const FlutterSecureStorage(
      aOptions: AndroidOptions(storageNamespace: 'shoplite_auth'),
    ),
  }) : _storage = storage;

  // One encrypted record keeps the token and user from different logins apart.
  static const _sessionKey = 'auth_session_v2';
  static const _legacySessionKey = 'auth_session_v1';
  final FlutterSecureStorage _storage;

  Future<void> saveSession(LoginResponseDto session) => _guard(() async {
    session.validate();
    final value = jsonEncode(session.toJson());
    try {
      await _storage.delete(key: _legacySessionKey);
      await _storage.write(key: _sessionKey, value: value);
    } catch (_) {
      // A write can fail after persistence. Never report success in that case.
      try {
        await _storage.delete(key: _sessionKey);
      } catch (_) {
        // Cleanup is best effort if the storage service itself is unavailable.
      }
      rethrow;
    }
  });

  Future<LoginResponseDto?> readSession() => _guard(() async {
    final value = await _storage.read(key: _sessionKey);
    if (value == null) {
      // DummyJSON sessions are incompatible; remove them and require login.
      await _storage.delete(key: _legacySessionKey);
      return null;
    }
    final session = LoginResponseDto.fromJson(
      jsonDecode(value) as Map<String, dynamic>,
    );
    session.validate();
    return session;
  });

  Future<String?> readToken() async => (await readSession())?.accessToken;

  // Attempt both deletes, preserving unrelated secure storage entries.
  Future<void> clearSession() => _guard(() async {
    await Future.wait([
      _storage.delete(key: _sessionKey),
      _storage.delete(key: _legacySessionKey),
    ]);
  });

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on AppFailure {
      rethrow;
    } on FormatException {
      throw const ParseFailure();
    } on TypeError {
      throw const ParseFailure();
    } catch (error, stackTrace) {
      throw reportUnexpectedFailure(error, stackTrace);
    }
  }
}
