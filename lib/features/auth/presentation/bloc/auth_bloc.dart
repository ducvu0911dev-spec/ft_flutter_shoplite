import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';

import '../../../../core/error/app_failure.dart';
import '../../domain/repositories/auth_repository.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required AuthRepository repository})
    : _repository = repository,
      super(const AuthState()) {
    on<AuthStarted>(_onStarted, transformer: droppable());
    on<LoginSubmitted>(_onLoginSubmitted, transformer: droppable());
    on<LogoutRequested>(_onLogoutRequested, transformer: droppable());
  }

  final AuthRepository _repository;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    // Startup restoration is not a way to reset an already resolved session.
    if (state.status != AuthStatus.unknown) return;
    try {
      final user = await _repository.restoreSession();
      // Another event may have resolved auth while this local read was pending.
      if (emit.isDone || state.status != AuthStatus.unknown) return;
      emit(
        state.copyWith(
          status: user == null
              ? AuthStatus.unauthenticated
              : AuthStatus.authenticated,
          user: user,
          failure: null,
        ),
      );
    } catch (error) {
      if (emit.isDone || state.status != AuthStatus.unknown) return;
      emit(
        state.copyWith(
          status: AuthStatus.failure,
          user: null,
          failure: _appFailure(error),
        ),
      );
    }
  }

  Future<void> _onLoginSubmitted(
    LoginSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    if (state.user != null) return;
    emit(
      state.copyWith(
        status: AuthStatus.authenticating,
        user: null,
        failure: null,
      ),
    );
    try {
      final user = await _repository.login(event.username, event.password);
      if (emit.isDone) return;
      emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          user: user,
          failure: null,
        ),
      );
    } catch (error) {
      if (emit.isDone) return;
      emit(
        state.copyWith(
          status: AuthStatus.failure,
          user: null,
          failure: _appFailure(error),
        ),
      );
    }
  }

  Future<void> _onLogoutRequested(
    LogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    // Logout is available only outside an in-progress login operation.
    if (state.status == AuthStatus.authenticating) return;
    try {
      await _repository.logout();
      if (emit.isDone) return;
      emit(
        state.copyWith(
          status: AuthStatus.unauthenticated,
          user: null,
          failure: null,
        ),
      );
    } catch (error) {
      if (emit.isDone) return;
      // A failed clear must not claim that an existing session was removed.
      emit(
        state.copyWith(
          status: state.user == null
              ? AuthStatus.failure
              : AuthStatus.authenticated,
          failure: _appFailure(error),
        ),
      );
    }
  }

  // Repository failures are already mapped. Unexpected implementation errors
  // still produce a safe state, without exposing or logging their details.
  AppFailure _appFailure(Object error) =>
      error is AppFailure ? error : const UnknownFailure();
}
