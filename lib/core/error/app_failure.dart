/// Safe failures shared by domain and data code; no framework dependencies.
sealed class AppFailure implements Exception {
  const AppFailure();

  String get message;
  bool get isRecoverable;

  @override
  String toString() => '$runtimeType: $message';
}

final class NetworkFailure extends AppFailure {
  const NetworkFailure();

  @override
  String get message => 'Unable to connect. Check your internet connection.';

  @override
  bool get isRecoverable => true;
}

final class TimeoutFailure extends AppFailure {
  const TimeoutFailure();

  @override
  String get message => 'The request took too long. Please try again.';

  @override
  bool get isRecoverable => true;
}

final class ServerFailure extends AppFailure {
  const ServerFailure(this.statusCode, {this.code});

  final int statusCode;

  /// Optional backend error code; raw server messages are never exposed.
  final String? code;

  @override
  String get message => isRecoverable
      ? 'The service is temporarily unavailable. Please try again later.'
      : 'The request could not be completed.';

  @override
  bool get isRecoverable => statusCode >= 500 && statusCode < 600;
}

final class ParseFailure extends AppFailure {
  const ParseFailure();

  @override
  String get message => 'The service returned data we could not read.';

  @override
  bool get isRecoverable => false;
}

final class UnknownFailure extends AppFailure {
  const UnknownFailure();

  @override
  String get message => 'Something went wrong. Please try again later.';

  @override
  bool get isRecoverable => false;
}

final class InvalidCredentialsFailure extends AppFailure {
  const InvalidCredentialsFailure();

  @override
  String get message => 'The email or password is incorrect.';

  @override
  bool get isRecoverable => false;
}

final class ProductNotFoundFailure extends AppFailure {
  const ProductNotFoundFailure();

  @override
  String get message => 'Product not found';

  @override
  bool get isRecoverable => false;
}

final class InvalidProductLinkFailure extends AppFailure {
  const InvalidProductLinkFailure();

  @override
  String get message => 'This product link is invalid.';

  @override
  bool get isRecoverable => false;
}

final class PageNotFoundFailure extends AppFailure {
  const PageNotFoundFailure();

  @override
  String get message => 'The page you requested could not be found.';

  @override
  bool get isRecoverable => false;
}

final class CartClearFailure extends AppFailure {
  const CartClearFailure();

  @override
  String get message => 'Order placed. The cart could not be cleared.';

  @override
  bool get isRecoverable => true;
}
