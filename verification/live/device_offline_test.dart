import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/core/network/api_config.dart';
import 'package:shoplite/core/network/base_remote_data_source.dart';
import 'package:shoplite/core/network/dio_client.dart';

class _Remote extends BaseRemoteDataSource {}

// Run explicitly while the test machine has no network connection.
void main() {
  test('actual device offline', () async {
    final dio = DioClient(tokenProvider: () => null).dio;
    addTearDown(() => dio.close(force: true));
    final health = Uri.parse(ApiConfig.baseUrl).replace(path: '/health');
    await expectLater(
      _Remote().guard(() => dio.get<dynamic>(health.toString())),
      throwsA(isA<NetworkFailure>()),
    );
  });
}
