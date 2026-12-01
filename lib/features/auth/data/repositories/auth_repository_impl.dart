import '../../../../core/error/app_failure.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_data_source.dart';
import '../datasources/auth_remote_data_source.dart';
import '../models/login_response_dto.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl({
    required AuthRemoteDataSource remoteDataSource,
    required AuthLocalDataSource localDataSource,
  }) : _remote = remoteDataSource,
       _local = localDataSource;

  final AuthRemoteDataSource _remote;
  final AuthLocalDataSource _local;

  @override
  Future<AuthUser> login(String username, String password) async {
    // Match the documented status and code, never the server message.
    final session = await _login(username, password);
    await _local.saveSession(session);
    return session.toEntity();
  }

  // Keep the DTO inside the data layer and preserve other app failures.
  Future<LoginResponseDto> _login(String username, String password) async {
    try {
      return await _remote.login(username, password);
    } on ServerFailure catch (failure) {
      if (failure.statusCode == 400 && failure.code == 'INVALID_CREDENTIALS') {
        throw const InvalidCredentialsFailure();
      }
      rethrow;
    }
  }

  @override
  Future<AuthUser?> restoreSession() async =>
      (await _local.readSession())?.toEntity();

  @override
  Future<void> logout() => _local.clearSession();
}
