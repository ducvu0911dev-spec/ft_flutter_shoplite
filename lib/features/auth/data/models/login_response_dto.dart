// Freezed forwards constructor annotations to generated fields.
// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/auth_user.dart';
import 'auth_user_dto.dart';

part 'login_response_dto.freezed.dart';
part 'login_response_dto.g.dart';

// Disable generated toString so a DTO cannot accidentally print its token.
@Freezed(toStringOverride: false)
abstract class LoginResponseDto with _$LoginResponseDto {
  const LoginResponseDto._();

  const factory LoginResponseDto({
    @JsonKey(name: 'access_token') required String accessToken,
    @JsonKey(name: 'token_type') required String tokenType,
    @JsonKey(name: 'expires_in') required int expiresIn,
    required AuthUserDto user,
  }) = _LoginResponseDto;

  factory LoginResponseDto.fromJson(Map<String, dynamic> json) =>
      _$LoginResponseDtoFromJson(json);

  AuthUser toEntity() => AuthUser(
    id: user.id,
    username: user.username,
    email: user.email,
    firstName: user.firstName,
    lastName: user.lastName,
    imageUrl: user.imageUrl,
    accessToken: accessToken,
  );

  /// Shared validation for both API responses and persisted sessions.
  void validate() {
    if (accessToken.trim().isEmpty || tokenType != 'bearer' || expiresIn <= 0) {
      throw const FormatException('Invalid session metadata.');
    }
  }
}
