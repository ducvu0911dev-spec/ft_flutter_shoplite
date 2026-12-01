import 'core/network/dio_client.dart';
import 'features/auth/data/datasources/auth_local_data_source.dart';
import 'features/auth/data/datasources/auth_remote_data_source.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/domain/repositories/auth_repository.dart';

/// Composition root. Presentation receives only the domain repository.
final class AppDependencies {
  AppDependencies._({
    required this.authRepository,
    required this.networkClient,
  });

  factory AppDependencies.create({AuthLocalDataSource? localDataSource}) {
    final local = localDataSource ?? const AuthLocalDataSource();
    final client = DioClient(tokenProvider: local.readToken);
    return AppDependencies._(
      authRepository: AuthRepositoryImpl(
        remoteDataSource: AuthRemoteDataSource(client.dio),
        localDataSource: local,
      ),
      networkClient: client,
    );
  }

  final AuthRepository authRepository;
  final DioClient networkClient;

  void dispose() => networkClient.dio.close(force: true);
}
