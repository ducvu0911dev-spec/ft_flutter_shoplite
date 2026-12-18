import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'api_config.dart';
import 'auth_interceptor.dart';
import 'fault_injection_interceptor.dart';
import 'safe_logging_interceptor.dart';

class DioClient {
  DioClient({required TokenProvider tokenProvider})
    : dio = Dio(
        BaseOptions(
          baseUrl: ApiConfig.baseUrl,
          connectTimeout: ApiConfig.connectTimeout,
          sendTimeout: ApiConfig.sendTimeout,
          receiveTimeout: ApiConfig.receiveTimeout,
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
        ),
      ) {
    if (kDebugMode) dio.interceptors.add(faultInjection!);
    dio.interceptors.add(AuthInterceptor(tokenProvider: tokenProvider));
    if (kDebugMode) dio.interceptors.add(SafeLoggingInterceptor());
  }

  final Dio dio;
  final FaultInjectionInterceptor? faultInjection = kDebugMode
      ? FaultInjectionInterceptor()
      : null;
}
