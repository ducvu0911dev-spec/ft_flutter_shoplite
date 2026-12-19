import 'dart:async';

import 'package:dio/dio.dart';

import '../error/app_error_reporter.dart';
import '../error/app_failure.dart';

/// Extend only from feature data-layer remote data sources.
abstract class BaseRemoteDataSource {
  const BaseRemoteDataSource();

  /// Include both the HTTP call and response parsing inside this boundary.
  Future<T> guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on AppFailure {
      rethrow;
    } on DioException catch (error) {
      throw _mapDioException(error);
    } on TimeoutException {
      throw const TimeoutFailure();
    } on FormatException {
      throw const ParseFailure();
    } on TypeError {
      throw const ParseFailure();
    } catch (error, stackTrace) {
      throw reportUnexpectedFailure(error, stackTrace);
    }
  }

  AppFailure _mapDioException(DioException error) => switch (error.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.transformTimeout => const TimeoutFailure(),
    DioExceptionType.connectionError => const NetworkFailure(),
    DioExceptionType.badResponse => switch (error.response?.statusCode) {
      final int statusCode => ServerFailure(
        statusCode,
        code: _errorCode(error.response?.data),
      ),
      null => const UnknownFailure(),
    },
    DioExceptionType.unknown => switch (error.error) {
      AppFailure failure => failure,
      FormatException() || TypeError() => const ParseFailure(),
      TimeoutException() => const TimeoutFailure(),
      final cause? => reportUnexpectedFailure(cause, error.stackTrace),
      null => const UnknownFailure(),
    },
    DioExceptionType.badCertificate ||
    DioExceptionType.cancel => const UnknownFailure(),
  };

  String? _errorCode(Object? data) {
    if (data is! Map) return null;
    final error = data['error'];
    if (error is! Map) return null;
    final code = error['code'];
    return code is String ? code : null;
  }
}
