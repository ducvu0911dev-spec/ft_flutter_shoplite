import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';

import 'app_error_reporter.dart';
import 'app_failure.dart';

void installAppErrorHandlers() {
  const reporter = AppErrorReporter();
  FlutterError.onError = (details) =>
      reporter.report(details.exception, details.stack ?? StackTrace.current);
  PlatformDispatcher.instance.onError = (error, stack) {
    reporter.report(error, stack);
    return true;
  };
  ErrorWidget.builder = _buildFriendlyErrorWidget;
}

Widget _buildFriendlyErrorWidget(FlutterErrorDetails _) => Center(
  child: Text(
    const UnknownFailure().message,
    textDirection: TextDirection.ltr,
    textAlign: TextAlign.center,
  ),
);
