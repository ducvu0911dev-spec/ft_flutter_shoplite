import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';

// Deliberately fake values; no live credentials or issued tokens in fixtures.
Map<String, dynamic> loginFixture() => {
  'id': 7,
  'username': 'test-user',
  'email': 'test@example.invalid',
  'firstName': 'Test',
  'lastName': 'User',
  'image': 'https://example.invalid/avatar.png',
  'accessToken': 'test-only-token',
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
