import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../core/error/app_failure.dart';
import '../models/login_response_dto.dart';

class AuthLocalDataSource {
  const AuthLocalDataSource({
    FlutterSecureStorage storage = const FlutterSecureStorage(
      aOptions: AndroidOptions(storageNamespace: 'shoplite_auth'),
    ),
  }) : _storage = storage;

  // One encrypted record keeps the token and user from different logins apart.
  static const _sessionKey = 'auth_session_v1';
  final FlutterSecureStorage _storage;

  Future<void> saveSession(LoginResponseDto session) => _guard(() async {
    if (session.accessToken.trim().isEmpty) {
      throw const FormatException('Missing access token.');
    }
    await _storage.write(key: _sessionKey, value: jsonEncode(session.toJson()));
  });

  Future<LoginResponseDto?> readSession() => _guard(() async {
    final value = await _storage.read(key: _sessionKey);
    if (value == null) return null;
    final session = LoginResponseDto.fromJson(
      jsonDecode(value) as Map<String, dynamic>,
    );
    if (session.accessToken.trim().isEmpty) {
      throw const FormatException('Missing access token.');
    }
    return session;
  });

  Future<String?> readToken() async => (await readSession())?.accessToken;

  // Delete only auth's record, preserving unrelated secure storage entries.
  Future<void> clearSession() =>
      _guard(() => _storage.delete(key: _sessionKey));

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on AppFailure {
      rethrow;
    } on FormatException {
      throw const ParseFailure();
    } on TypeError {
      throw const ParseFailure();
    } catch (_) {
      // Platform storage errors must not leak through the domain boundary.
      throw const UnknownFailure();
    }
  }
}
