import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

enum FaultInjectionMode {
  none,
  offline,
  timeout,
  http404,
  http500,
  malformedJson,
}

/// Simulates failures before the transport sends a request.
final class FaultInjectionInterceptor extends Interceptor {
  FaultInjectionMode mode = FaultInjectionMode.none;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (!kDebugMode) {
      handler.next(options);
      return;
    }

    final error = switch (mode) {
      FaultInjectionMode.none => null,
      FaultInjectionMode.offline => DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      ),
      FaultInjectionMode.timeout => DioException(
        requestOptions: options,
        type: DioExceptionType.receiveTimeout,
      ),
      FaultInjectionMode.http404 => _httpError(options, 404),
      FaultInjectionMode.http500 => _httpError(options, 500),
      FaultInjectionMode.malformedJson => DioException(
        requestOptions: options,
        error: const FormatException('Simulated malformed JSON response.'),
      ),
    };
    if (error == null) {
      handler.next(options);
    } else {
      handler.reject(error, true);
    }
  }

  DioException _httpError(RequestOptions options, int status) =>
      DioException.badResponse(
        statusCode: status,
        requestOptions: options,
        response: Response<Object?>(
          requestOptions: options,
          statusCode: status,
        ),
      );
}
