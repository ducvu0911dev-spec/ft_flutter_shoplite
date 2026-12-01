import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/auth_user.dart';

part 'login_response_dto.freezed.dart';
part 'login_response_dto.g.dart';

// Disable generated toString so a DTO cannot accidentally print its token.
@Freezed(toStringOverride: false)
abstract class LoginResponseDto with _$LoginResponseDto {
  const LoginResponseDto._();

  const factory LoginResponseDto({
    required int id,
    required String username,
    required String email,
    required String firstName,
    required String lastName,
    @JsonKey(name: 'image') String? imageUrl,
    required String accessToken,
  }) = _LoginResponseDto;

  factory LoginResponseDto.fromJson(Map<String, dynamic> json) =>
      _$LoginResponseDtoFromJson(json);

  AuthUser toEntity() => AuthUser(
    id: id,
    username: username,
    email: email,
    firstName: firstName,
    lastName: lastName,
    imageUrl: imageUrl,
    accessToken: accessToken,
  );
}
