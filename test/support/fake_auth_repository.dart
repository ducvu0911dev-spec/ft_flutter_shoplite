import 'package:shoplite/features/auth/domain/entities/auth_user.dart';
import 'package:shoplite/features/auth/domain/repositories/auth_repository.dart';

const authTestUser = AuthUser(
  id: 7,
  username: 'test-user',
  email: 'test@example.invalid',
  firstName: 'Test',
  lastName: 'User',
  accessToken: 'test-only-token',
);

/// Domain-only fake: its session survives reconstruction of the app widget.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.user});

  AuthUser? user;
  Future<AuthUser?> Function()? onRestore;
  Future<AuthUser> Function(String, String)? onLogin;
  Future<void> Function()? onLogout;
  int restoreCalls = 0;
  int loginCalls = 0;
  int logoutCalls = 0;

  @override
  Future<AuthUser?> restoreSession() async {
    restoreCalls++;
    return onRestore == null ? user : onRestore!();
  }

  @override
  Future<AuthUser> login(String email, String password) async {
    loginCalls++;
    final result = onLogin == null
        ? authTestUser
        : await onLogin!(email, password);
    user = result;
    return result;
  }

  @override
  Future<void> logout() async {
    logoutCalls++;
    await onLogout?.call();
    user = null;
  }
}
