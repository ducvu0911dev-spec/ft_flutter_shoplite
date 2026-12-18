import 'package:flutter/foundation.dart';

final class AppErrorReporter {
  const AppErrorReporter();

  void report(Object error, StackTrace stackTrace) {
    if (kDebugMode) {
      // Exception messages can contain credentials or response data.
      debugPrint('ShopLite error: ${error.runtimeType}\n$stackTrace');
    }
  }
}
