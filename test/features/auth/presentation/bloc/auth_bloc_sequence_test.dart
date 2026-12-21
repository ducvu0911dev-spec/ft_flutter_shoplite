import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/features/auth/domain/repositories/auth_repository.dart';
import 'package:shoplite/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:shoplite/features/auth/presentation/bloc/auth_event.dart';
import 'package:shoplite/features/auth/presentation/bloc/auth_state.dart';

import '../../../../support/fake_auth_repository.dart' show authTestUser;

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  const email = 'test@example.invalid';
  const password = 'test-only-password';
  late _MockAuthRepository repository;

  setUp(() => repository = _MockAuthRepository());

  blocTest<AuthBloc, AuthState>(
    'emits [authenticating, authenticated] when login succeeds',
    // Arrange.
    setUp: () {
      when(
        () => repository.login(email, password),
      ).thenAnswer((_) async => authTestUser);
    },
    build: () => AuthBloc(repository: repository),
    seed: () => const AuthState(status: AuthStatus.unauthenticated),
    // Act.
    act: (bloc) => bloc.add(const LoginSubmitted(email, password)),
    // Assert the complete sequence, including user and failure fields.
    expect: () => [
      const AuthState(status: AuthStatus.authenticating),
      const AuthState(status: AuthStatus.authenticated, user: authTestUser),
    ],
    verify: (_) {
      verify(() => repository.login(email, password)).called(1);
      verifyNoMoreInteractions(repository);
    },
  );

  blocTest<AuthBloc, AuthState>(
    'emits [authenticating, failure] and never authenticated when credentials are invalid',
    // Arrange.
    setUp: () {
      when(
        () => repository.login(email, password),
      ).thenAnswer((_) async => throw const InvalidCredentialsFailure());
    },
    build: () => AuthBloc(repository: repository),
    seed: () => const AuthState(status: AuthStatus.unauthenticated),
    // Act.
    act: (bloc) => bloc.add(const LoginSubmitted(email, password)),
    // Assert. Any additional authenticated emission fails this exact sequence.
    expect: () => [
      const AuthState(status: AuthStatus.authenticating),
      const AuthState(
        status: AuthStatus.failure,
        failure: InvalidCredentialsFailure(),
      ),
    ],
    verify: (_) {
      verify(() => repository.login(email, password)).called(1);
      verifyNoMoreInteractions(repository);
    },
  );
}
