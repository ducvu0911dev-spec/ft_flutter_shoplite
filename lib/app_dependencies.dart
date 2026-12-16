import 'core/network/dio_client.dart';
import 'features/auth/data/datasources/auth_local_data_source.dart';
import 'features/auth/data/datasources/auth_remote_data_source.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/domain/repositories/auth_repository.dart';
import 'features/products/data/datasources/product_local_data_source.dart';
import 'features/products/data/datasources/product_remote_data_source.dart';
import 'features/products/data/repositories/product_cache_policy.dart';
import 'features/products/data/repositories/product_repository_impl.dart';
import 'features/products/domain/repositories/product_repository.dart';

/// Composition root. Presentation receives only the domain repository.
final class AppDependencies {
  AppDependencies._({
    required this.authRepository,
    required this.productRepository,
    required this.networkClient,
  });

  factory AppDependencies.create({
    AuthLocalDataSource? localDataSource,
    required ProductLocalDataSource productLocalDataSource,
  }) {
    final local = localDataSource ?? const AuthLocalDataSource();
    final client = DioClient(tokenProvider: local.readToken);
    return AppDependencies._(
      authRepository: AuthRepositoryImpl(
        remoteDataSource: AuthRemoteDataSource(client.dio),
        localDataSource: local,
      ),
      productRepository: ProductRepositoryImpl(
        remoteDataSource: ProductRemoteDataSource(client.dio),
        cachePolicy: ProductCachePolicy(productLocalDataSource),
      ),
      networkClient: client,
    );
  }

  final AuthRepository authRepository;
  final ProductRepository productRepository;
  final DioClient networkClient;

  void dispose() => networkClient.dio.close(force: true);
}
