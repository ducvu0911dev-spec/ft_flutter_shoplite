import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/features/auth/data/models/login_response_dto.dart';

import '../../support/auth_fixtures.dart';

void main() {
  test('maps nested snake_case profile and top-level token to domain', () {
    final json = loginFixture();
    final profile = json['user'] as Map<String, dynamic>;
    final dto = LoginResponseDto.fromJson(json);
    final user = dto.toEntity();
    expect(user.id, profile['id']);
    expect(user.username, profile['username']);
    expect(user.email, profile['email']);
    expect(user.firstName, profile['first_name']);
    expect(user.lastName, profile['last_name']);
    expect(user.imageUrl, profile['image_url']);
    expect(user.accessToken, json['access_token']);
    expect(dto.tokenType, 'bearer');
    expect(dto.expiresIn, 120); // Honor the server value, not a fixed hour.
    expect(dto.user.name, profile['name']);
    expect(dto.user.createdAt.isUtc, true);
    expect(dto.toJson(), json);
    expect(LoginResponseDto.fromJson(dto.toJson()), dto);
    expect(dto.toString(), isNot(contains(dto.accessToken)));
    expect(user.toString(), isNot(contains(user.accessToken)));
  });

  test(
    'nullable image and empty names are preserved without splitting name',
    () {
      final json = loginFixture();
      final profile = json['user'] as Map<String, dynamic>;
      profile['image_url'] = null;
      profile['first_name'] = '';
      profile['last_name'] = '';
      json['refreshToken'] = 'test-only-refresh-placeholder';
      final dto = LoginResponseDto.fromJson(json);
      expect(dto.toEntity().imageUrl, isNull);
      expect(dto.toEntity().firstName, '');
      expect(dto.toEntity().lastName, '');
      expect(dto.toJson().containsKey('refreshToken'), false);
      expect(dto.toJson().containsKey('password'), false);
    },
  );

  test('missing token and invalid nested field types fail decoding', () {
    expect(
      () => LoginResponseDto.fromJson(loginFixture()..remove('access_token')),
      throwsA(isA<TypeError>()),
    );
    final json = loginFixture();
    (json['user'] as Map<String, dynamic>)['id'] = 'invalid';
    expect(() => LoginResponseDto.fromJson(json), throwsA(isA<TypeError>()));
    (json['user'] as Map<String, dynamic>)['id'] = 7;
    (json['user'] as Map<String, dynamic>)['created_at'] = 'invalid';
    expect(
      () => LoginResponseDto.fromJson(json),
      throwsA(isA<FormatException>()),
    );
  });
}
