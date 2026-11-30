import 'package:flutter/material.dart';

import '../error/app_failure.dart';
import 'app_button.dart';

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required String message, this.onRetry})
    : _message = message,
      _failure = null;

  const ErrorView.fromFailure(AppFailure failure, {super.key, this.onRetry})
    : _failure = failure,
      _message = null;

  final String? _message;
  final AppFailure? _failure;
  final VoidCallback? onRetry;

  String get message => _failure?.message ?? _message!;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final retry = (_failure?.isRecoverable ?? true) ? onRetry : null;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            if (retry != null) ...[
              const SizedBox(height: 16),
              AppButton(label: 'Try again', onPressed: retry),
            ],
          ],
        ),
      ),
    );
  }
}
