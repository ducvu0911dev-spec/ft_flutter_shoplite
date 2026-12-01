import 'package:dio/dio.dart';

import '../../../../core/network/base_remote_data_source.dart';
import '../models/login_response_dto.dart';

class AuthRemoteDataSource extends BaseRemoteDataSource {
  const AuthRemoteDataSource(this._dio);

  static const _loginPath = '/auth/login';
  final Dio _dio;

  Future<LoginResponseDto> login(String username, String password) => guard(
    () async {
      final response = await _dio.post<Map<String, dynamic>>(
        _loginPath,
        data: {'username': username, 'password': password},
      );
      final data = response.data;
      if (data == null) throw const FormatException('Missing login response.');
      final dto = LoginResponseDto.fromJson(data);
      if (dto.accessToken.trim().isEmpty) {
        throw const FormatException('Missing access token.');
      }
      return dto;
    },
  );
}
