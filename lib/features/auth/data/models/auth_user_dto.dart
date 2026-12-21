// Freezed forwards constructor annotations to generated fields.
// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth_user_dto.freezed.dart';
part 'auth_user_dto.g.dart';

@Freezed(toStringOverride: false)
abstract class AuthUserDto with _$AuthUserDto {
  const factory AuthUserDto({
    required int id,
    required String name,
    required String username,
    required String email,
    @JsonKey(name: 'first_name') required String firstName,
    @JsonKey(name: 'last_name') required String lastName,
    @JsonKey(name: 'image_url') required String? imageUrl,
    @JsonKey(name: 'created_at') required DateTime createdAt,
  }) = _AuthUserDto;

  factory AuthUserDto.fromJson(Map<String, dynamic> json) =>
      _$AuthUserDtoFromJson(json);
}
