import 'dart:async';

import 'package:dio/dio.dart';

/// Reads the current token for each request. Storage will be wired in later.
typedef TokenProvider = FutureOr<String?> Function();

String? _noToken() => null;

class AuthInterceptor extends Interceptor {
  AuthInterceptor({TokenProvider tokenProvider = _noToken})
    : _tokenProvider = tokenProvider;

  final TokenProvider _tokenProvider;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      final token = await _tokenProvider();
      if (token != null) {
        options.headers.removeWhere(
          (key, _) => key.toLowerCase() == 'authorization',
        );
        options.headers['Authorization'] = 'Bearer $token';
      }
      handler.next(options);
    } catch (error, stackTrace) {
      // Complete the interceptor even when future storage reads fail.
      handler.reject(
        DioException(
          requestOptions: options,
          error: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }
}
