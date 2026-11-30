import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Logs only metadata, never headers, URLs, bodies, or exception messages.
/// Omitting payloads also protects nested, encoded, and multipart passwords.
class SafeLoggingInterceptor extends Interceptor {
  SafeLoggingInterceptor({bool enabled = true, void Function(String)? log})
    : _enabled = kDebugMode && enabled,
      _log = log ?? _debugLog;

  final bool _enabled;
  final void Function(String) _log;

  static void _debugLog(String message) => debugPrint(message);

  void _write(String message) {
    if (_enabled) _log(message);
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    _write('HTTP request ${_safeMethod(options.method)}');
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    _write('HTTP response ${response.statusCode}');
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _write('HTTP error ${err.type.name} status=${err.response?.statusCode}');
    handler.next(err);
  }

  // Never echo an arbitrary custom method that could contain sensitive data.
  String _safeMethod(String method) => switch (method.toUpperCase()) {
    'GET' ||
    'POST' ||
    'PUT' ||
    'PATCH' ||
    'DELETE' ||
    'HEAD' ||
    'OPTIONS' => method.toUpperCase(),
    _ => 'OTHER',
  };
}
