import 'package:flutter/foundation.dart';

import 'app_failure.dart';

AppFailure reportUnexpectedFailure(Object error, StackTrace stackTrace) {
  if (error is AppFailure) return error;
  const AppErrorReporter().report(error, stackTrace);
  return const UnknownFailure();
}

final class AppErrorReporter {
  const AppErrorReporter();

  void report(Object error, StackTrace stackTrace) {
    if (kDebugMode) {
      // Exception messages can contain credentials or response data.
      debugPrint('ShopLite error: ${error.runtimeType}\n$stackTrace');
    }
  }
}
