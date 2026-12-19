import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/error/app_failure.dart';

void main() {
  test('failures expose safe messages and correct retry guidance', () {
    final cases = <AppFailure, bool>{
      const NetworkFailure(): true,
      const TimeoutFailure(): true,
      const ServerFailure(400): false,
      const ServerFailure(401): false,
      const ServerFailure(404): false,
      const ServerFailure(499): false,
      const ServerFailure(500): true,
      const ServerFailure(503): true,
      const ServerFailure(599): true,
      const ServerFailure(600): false,
      const ParseFailure(): false,
      const UnknownFailure(): false,
      const InvalidCredentialsFailure(): false,
      const ProductNotFoundFailure(): false,
      const InvalidProductLinkFailure(): false,
      const PageNotFoundFailure(): false,
      const CartClearFailure(): true,
    };
    for (final entry in cases.entries) {
      expect(entry.key.isRecoverable, entry.value);
      expect(entry.key.message, isNotEmpty);
      expect(entry.key.toString(), contains(entry.key.message));
    }
  });
}
