import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';

// Deliberately fake values; no live credentials or issued tokens in fixtures.
Map<String, dynamic> loginFixture() => {
  'access_token': 'test-only-token',
  'token_type': 'bearer',
  'expires_in': 120,
  'user': <String, dynamic>{
    'id': 7,
    'name': 'Test User',
    'username': 'test-user',
    'email': 'test@example.invalid',
    'first_name': 'Test',
    'last_name': 'User',
    'image_url': 'https://example.invalid/avatar.png',
    'created_at': '2026-12-01T00:00:00.000Z',
  },
};

class AuthTestAdapter implements HttpClientAdapter {
  AuthTestAdapter(this.respond);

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
