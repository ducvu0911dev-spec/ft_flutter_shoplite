import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/features/auth/data/models/login_response_dto.dart';

import '../../support/auth_fixtures.dart';

void main() {
  test('maps every live-response field to a pure domain user', () {
    final json = loginFixture();
    final dto = LoginResponseDto.fromJson(json);
    final user = dto.toEntity();
    expect(user.id, json['id']);
    expect(user.username, json['username']);
    expect(user.email, json['email']);
    expect(user.firstName, json['firstName']);
    expect(user.lastName, json['lastName']);
    expect(user.imageUrl, json['image']);
    expect(user.accessToken, json['accessToken']);
    expect(LoginResponseDto.fromJson(dto.toJson()), dto);
    expect(dto.toString(), isNot(contains(dto.accessToken)));
    expect(user.toString(), isNot(contains(user.accessToken)));
  });

  test('image is optional and unknown API fields are not persisted', () {
    final json = loginFixture()..remove('image');
    json['refreshToken'] = 'test-only-refresh-placeholder';
    final dto = LoginResponseDto.fromJson(json);
    expect(dto.toEntity().imageUrl, isNull);
    expect(dto.toJson().containsKey('refreshToken'), false);
    expect(dto.toJson().containsKey('password'), false);
  });

  test('missing accessToken and invalid field types fail decoding', () {
    expect(
      () => LoginResponseDto.fromJson(loginFixture()..remove('accessToken')),
      throwsA(isA<TypeError>()),
    );
    expect(
      () => LoginResponseDto.fromJson(loginFixture()..['id'] = 'invalid'),
      throwsA(isA<TypeError>()),
    );
  });
}
