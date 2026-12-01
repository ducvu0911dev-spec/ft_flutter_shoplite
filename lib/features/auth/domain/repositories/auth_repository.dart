import '../entities/auth_user.dart';

abstract interface class AuthRepository {
  /// Authenticates and saves a session, or throws an app-level failure.
  Future<AuthUser> login(String username, String password);

  /// Reads the saved session locally; does not validate expiry or call the API.
  Future<AuthUser?> restoreSession();

  /// Clears the local session without calling the API.
  Future<void> logout();
}
