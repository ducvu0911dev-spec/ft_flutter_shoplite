import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/features/auth/domain/entities/auth_user.dart';
import 'package:shoplite/features/auth/domain/repositories/auth_repository.dart';
import 'package:shoplite/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:shoplite/features/auth/presentation/bloc/auth_event.dart';
import 'package:shoplite/features/auth/presentation/bloc/auth_state.dart';

const _user = AuthUser(
  id: 7,
  username: 'test-user',
  email: 'test@example.invalid',
  firstName: 'Test',
  lastName: 'User',
  accessToken: 'test-only-token',
);

class _Repository implements AuthRepository {
  Future<AuthUser?> Function()? onRestore;
  Future<AuthUser> Function(String, String)? onLogin;
  Future<void> Function()? onLogout;
  int restoreCalls = 0;
  int loginCalls = 0;
  int logoutCalls = 0;

  @override
  Future<AuthUser?> restoreSession() async {
    restoreCalls++;
    return onRestore?.call();
  }

  @override
  Future<AuthUser> login(String email, String password) async {
    loginCalls++;
    return onLogin == null ? _user : onLogin!(email, password);
  }

  @override
  Future<void> logout() async {
    logoutCalls++;
    await onLogout?.call();
  }
}

Future<void> _dispatchUntil(
  AuthBloc bloc,
  AuthEvent event,
  AuthStatus status,
) async {
  final done = bloc.stream.firstWhere((state) => state.status == status);
  bloc.add(event);
  await done;
  // Let the handler finish before sending an intentional subsequent attempt.
  await Future<void>.delayed(Duration.zero);
}

void main() {
  late _Repository repository;
  late AuthBloc bloc;
  late List<AuthState> states;
  late StreamSubscription<AuthState> subscription;

  setUp(() {
    repository = _Repository();
    bloc = AuthBloc(repository: repository);
    states = [];
    subscription = bloc.stream.listen(states.add);
  });

  tearDown(() async {
    await bloc.close();
    await subscription.cancel();
  });

  test(
    'initial state is unknown and construction does not call repository',
    () {
      expect(bloc.state, const AuthState());
      expect(repository.restoreCalls, 0);
      expect(repository.loginCalls, 0);
      expect(repository.logoutCalls, 0);
    },
  );

  test(
    'Freezed copyWith preserves the original and clears nullable fields',
    () {
      const original = AuthState(
        status: AuthStatus.authenticated,
        user: _user,
        failure: TimeoutFailure(),
      );
      final cleared = original.copyWith(
        status: AuthStatus.unauthenticated,
        user: null,
        failure: null,
      );
      expect(original.user, same(_user));
      expect(original.failure, isA<TimeoutFailure>());
      expect(cleared, const AuthState(status: AuthStatus.unauthenticated));
      expect(original.toString(), isNot(contains(_user.accessToken)));
      expect(
        const LoginSubmitted(
          'test@example.invalid',
          'private-test-value',
        ).toString(),
        isNot(contains('private-test-value')),
      );
    },
  );

  test(
    'AuthStarted restores the stored user without a login request',
    () async {
      repository.onRestore = () async => _user;
      await _dispatchUntil(bloc, const AuthStarted(), AuthStatus.authenticated);
      expect(states, [
        const AuthState(status: AuthStatus.authenticated, user: _user),
      ]);
      expect(repository.restoreCalls, 1);
      expect(repository.loginCalls, 0);
    },
  );

  test('AuthStarted with no saved session becomes unauthenticated', () async {
    await _dispatchUntil(bloc, const AuthStarted(), AuthStatus.unauthenticated);
    expect(states, [const AuthState(status: AuthStatus.unauthenticated)]);
    expect(repository.restoreCalls, 1);
  });

  test(
    'AuthStarted failure resolves unknown into a safe failure state',
    () async {
      const failure = ParseFailure();
      repository.onRestore = () async => throw failure;
      await _dispatchUntil(bloc, const AuthStarted(), AuthStatus.failure);
      expect(states, [
        const AuthState(status: AuthStatus.failure, failure: failure),
      ]);
    },
  );

  test('unexpected restore exception becomes UnknownFailure', () async {
    repository.onRestore = () async =>
        throw StateError('private implementation detail');
    await _dispatchUntil(bloc, const AuthStarted(), AuthStatus.failure);
    expect(bloc.state.failure, isA<UnknownFailure>());
    expect(bloc.state.user, isNull);
  });

  test('successful login emits authenticating then authenticated', () async {
    repository.onLogin = (email, password) async {
      expect(email, 'test@example.invalid');
      expect(password, ' Test Password ');
      return _user;
    };
    await _dispatchUntil(
      bloc,
      const LoginSubmitted('test@example.invalid', ' Test Password '),
      AuthStatus.authenticated,
    );
    expect(states, [
      const AuthState(status: AuthStatus.authenticating),
      const AuthState(status: AuthStatus.authenticated, user: _user),
    ]);
    expect(repository.loginCalls, 1);
  });

  for (final failure in <AppFailure>[
    const InvalidCredentialsFailure(),
    const NetworkFailure(),
    const TimeoutFailure(),
  ]) {
    test('login preserves ${failure.runtimeType} for presentation', () async {
      repository.onLogin = (_, _) async => throw failure;
      await _dispatchUntil(
        bloc,
        const LoginSubmitted('test@example.invalid', 'test-password'),
        AuthStatus.failure,
      );
      expect(states, [
        const AuthState(status: AuthStatus.authenticating),
        AuthState(status: AuthStatus.failure, failure: failure),
      ]);
      expect(bloc.state.failure, same(failure));
      expect(bloc.state.user, isNull);
    });
  }

  test('unexpected login exception becomes UnknownFailure', () async {
    repository.onLogin = (_, _) async =>
        throw StateError('private implementation detail');
    await _dispatchUntil(
      bloc,
      const LoginSubmitted('test@example.invalid', 'test-password'),
      AuthStatus.failure,
    );
    expect(bloc.state.failure, isA<UnknownFailure>());
  });

  test('droppable sends one request while two submissions overlap', () async {
    final started = Completer<void>();
    final result = Completer<AuthUser>();
    repository.onLogin = (_, _) {
      started.complete();
      return result.future;
    };
    bloc.add(const LoginSubmitted('test@example.invalid', 'test-password'));
    await started.future;
    bloc.add(
      const LoginSubmitted('test@example.invalid', 'second-test-password'),
    );
    await Future<void>.delayed(Duration.zero);
    final done = bloc.stream.firstWhere(
      (s) => s.status == AuthStatus.authenticated,
    );
    result.complete(_user);
    await done;
    await Future<void>.delayed(Duration.zero);
    expect(repository.loginCalls, 1);
    expect(states, [
      const AuthState(status: AuthStatus.authenticating),
      const AuthState(status: AuthStatus.authenticated, user: _user),
    ]);
  });

  test('retry clears old failure and can succeed', () async {
    repository.onLogin = (_, _) async {
      if (repository.loginCalls == 1) throw const InvalidCredentialsFailure();
      return _user;
    };
    await _dispatchUntil(
      bloc,
      const LoginSubmitted('test@example.invalid', 'test-password'),
      AuthStatus.failure,
    );
    await _dispatchUntil(
      bloc,
      const LoginSubmitted('test@example.invalid', 'corrected-test-password'),
      AuthStatus.authenticated,
    );
    expect(states, [
      const AuthState(status: AuthStatus.authenticating),
      const AuthState(
        status: AuthStatus.failure,
        failure: InvalidCredentialsFailure(),
      ),
      const AuthState(status: AuthStatus.authenticating),
      const AuthState(status: AuthStatus.authenticated, user: _user),
    ]);
    expect(repository.loginCalls, 2);
    expect(bloc.state.failure, isNull);
  });

  test('logout clears user and any prior failure', () async {
    repository.onRestore = () async => _user;
    await _dispatchUntil(bloc, const AuthStarted(), AuthStatus.authenticated);
    await _dispatchUntil(
      bloc,
      const LogoutRequested(),
      AuthStatus.unauthenticated,
    );
    expect(states.last, const AuthState(status: AuthStatus.unauthenticated));
    expect(repository.logoutCalls, 1);
    expect(repository.loginCalls, 0);
  });

  test(
    'failed logout retains the authenticated user and exposes failure',
    () async {
      repository.onRestore = () async => _user;
      await _dispatchUntil(bloc, const AuthStarted(), AuthStatus.authenticated);
      repository.onLogout = () async => throw const UnknownFailure();
      final done = bloc.stream.firstWhere((s) => s.failure != null);
      bloc.add(const LogoutRequested());
      await done;
      expect(
        bloc.state,
        const AuthState(
          status: AuthStatus.authenticated,
          user: _user,
          failure: UnknownFailure(),
        ),
      );
    },
  );

  test(
    'unexpected logout error without a user produces safe failure',
    () async {
      repository.onLogout = () async =>
          throw StateError('private implementation detail');
      await _dispatchUntil(bloc, const LogoutRequested(), AuthStatus.failure);
      expect(bloc.state.failure, isA<UnknownFailure>());
      expect(bloc.state.user, isNull);
    },
  );

  test('late restore result does not overwrite completed login', () async {
    final started = Completer<void>();
    final restored = Completer<AuthUser?>();
    repository.onRestore = () {
      started.complete();
      return restored.future;
    };
    bloc.add(const AuthStarted());
    await started.future;
    await _dispatchUntil(
      bloc,
      const LoginSubmitted('test@example.invalid', 'test-password'),
      AuthStatus.authenticated,
    );
    restored.complete(null);
    await Future<void>.delayed(Duration.zero);
    expect(
      bloc.state,
      const AuthState(status: AuthStatus.authenticated, user: _user),
    );
    expect(states.length, 2);
  });

  test('late restore failure does not overwrite completed login', () async {
    final started = Completer<void>();
    final restored = Completer<AuthUser?>();
    repository.onRestore = () {
      started.complete();
      return restored.future;
    };
    bloc.add(const AuthStarted());
    await started.future;
    await _dispatchUntil(
      bloc,
      const LoginSubmitted('test@example.invalid', 'test-password'),
      AuthStatus.authenticated,
    );
    restored.completeError(const ParseFailure());
    await Future<void>.delayed(Duration.zero);
    expect(
      bloc.state,
      const AuthState(status: AuthStatus.authenticated, user: _user),
    );
    expect(states.length, 2);
  });

  test('late restore cannot bring back a logged-out user', () async {
    final started = Completer<void>();
    final restored = Completer<AuthUser?>();
    repository.onRestore = () {
      started.complete();
      return restored.future;
    };
    bloc.add(const AuthStarted());
    await started.future;
    await _dispatchUntil(
      bloc,
      const LogoutRequested(),
      AuthStatus.unauthenticated,
    );
    restored.complete(_user);
    await Future<void>.delayed(Duration.zero);
    expect(states, [const AuthState(status: AuthStatus.unauthenticated)]);
  });

  test('startup is not rerun after auth has been resolved', () async {
    await _dispatchUntil(bloc, const AuthStarted(), AuthStatus.unauthenticated);
    bloc.add(const AuthStarted());
    await Future<void>.delayed(Duration.zero);
    expect(repository.restoreCalls, 1);
    expect(states.length, 1);
  });

  test('an authenticated user cannot start another login', () async {
    repository.onRestore = () async => _user;
    await _dispatchUntil(bloc, const AuthStarted(), AuthStatus.authenticated);
    bloc.add(const LoginSubmitted('test@example.invalid', 'test-password'));
    await Future<void>.delayed(Duration.zero);
    expect(repository.loginCalls, 0);
  });
}
