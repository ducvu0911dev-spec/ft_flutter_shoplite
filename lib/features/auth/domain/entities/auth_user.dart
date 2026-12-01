/// An authenticated user. Treat accessToken as sensitive; never log it.
final class AuthUser {
  const AuthUser({
    required this.id,
    required this.username,
    required this.email,
    required this.firstName,
    required this.lastName,
    this.imageUrl,
    required this.accessToken,
  });

  final int id;
  final String username;
  final String email;
  final String firstName;
  final String lastName;
  final String? imageUrl;
  final String accessToken;
}
