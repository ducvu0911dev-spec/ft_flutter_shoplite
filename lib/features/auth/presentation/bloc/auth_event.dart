sealed class AuthEvent {
  const AuthEvent();
}

final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

// Use the default object toString: credentials must never be rendered in logs.
final class LoginSubmitted extends AuthEvent {
  const LoginSubmitted(this.username, this.password);

  final String username;
  final String password;
}

final class LogoutRequested extends AuthEvent {
  const LogoutRequested();
}
