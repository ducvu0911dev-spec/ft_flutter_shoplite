import '../../../../core/error/app_failure.dart';
import '../datasources/product_local_data_source.dart';

final class ProductCachePolicy {
  const ProductCachePolicy(this._local, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  static const ttl = Duration(minutes: 10);

  final ProductLocalDataSource _local;
  final DateTime Function() _now;

  Future<({T data, bool isStale})> load<T>({
    required String key,
    required T Function(Object?) decode,
    required Future<({Object? json, T data})> Function() fetch,
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final entry = await _local.read(key, decode);
      if (entry != null) {
        final age = _now().difference(entry.cachedAt);
        if (!age.isNegative && age <= ttl) {
          return (data: entry.data, isStale: false);
        }
      }
    }

    final ({Object? json, T data}) response;
    try {
      response = await fetch();
    } on AppFailure catch (failure) {
      if (failure.isRecoverable) {
        final entry = await _local.read(key, decode);
        if (entry != null) return (data: entry.data, isStale: true);
      }
      rethrow;
    }

    await _local.write(key, _now(), response.json);
    return (data: response.data, isStale: false);
  }
}
