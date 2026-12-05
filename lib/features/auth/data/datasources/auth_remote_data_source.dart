import 'package:dio/dio.dart';

import '../../../../core/network/base_remote_data_source.dart';
import '../models/login_response_dto.dart';

class AuthRemoteDataSource extends BaseRemoteDataSource {
  const AuthRemoteDataSource(this._dio);

  static const _loginPath = 'auth/login';
  final Dio _dio;

  Future<LoginResponseDto> login(String email, String password) => guard(
    () async {
      final response = await _dio.post<Map<String, dynamic>>(
        _loginPath,
        data: {'email': email, 'password': password},
      );
      final data = response.data;
      if (data == null) throw const FormatException('Missing login response.');
      final dto = LoginResponseDto.fromJson(data);
      dto.validate();
      return dto;
    },
  );
}
