import 'dart:async';

import 'package:ecommerce_app/features/auth/domain/entities/user_entity.dart';
import 'package:ecommerce_app/features/auth/domain/use_cases/auth_use_cases.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required SignIn signIn,
    required SignUp signUp,
    required SignOut signOut,
    required WatchAuth watchAuth,
    required SignInWithGoogle signInWithGoogle,
    required SendPasswordReset sendPasswordReset,
  }) : _signIn = signIn,
       _signUp = signUp,
       _signOut = signOut,
       _watchAuth = watchAuth,
       _signInWithGoogle = signInWithGoogle,
       _sendPasswordReset = sendPasswordReset,
       super(const AuthState.unknown()) {
    on<AuthStarted>(_onStarted);
    on<AuthSignInRequested>(_onSignIn);
    on<AuthSignUpRequested>(_onSignUp);
    on<AuthGoogleRequested>(_onGoogle);
    on<AuthSignOutRequested>(_onSignOut);
    on<AuthPasswordResetRequested>(_onReset);
    on<AuthUserChanged>(_onUserChanged);
  }

  final SignIn _signIn;
  final SignUp _signUp;
  final SignOut _signOut;
  final WatchAuth _watchAuth;
  final SignInWithGoogle _signInWithGoogle;
  final SendPasswordReset _sendPasswordReset;
  StreamSubscription<UserEntity?>? _subscription;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    await _subscription?.cancel();
    _subscription = _watchAuth().listen((user) => add(AuthUserChanged(user)));
  }

  void _onUserChanged(AuthUserChanged event, Emitter<AuthState> emit) {
    final user = event.user;
    if (user == null) {
      emit(const AuthState.unauthenticated());
    } else {
      emit(AuthState.authenticated(user));
    }
  }

  Future<void> _onSignIn(
    AuthSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading, message: null));
    final result = await _signIn(email: event.email, password: event.password);
    result.fold(
      (failure) => emit(
        state.copyWith(status: AuthStatus.unauthenticated, message: failure.message),
      ),
      (user) => emit(AuthState.authenticated(user)),
    );
  }

  Future<void> _onSignUp(
    AuthSignUpRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading, message: null));
    final result = await _signUp(
      email: event.email,
      password: event.password,
      displayName: event.displayName,
    );
    result.fold(
      (failure) => emit(
        state.copyWith(status: AuthStatus.unauthenticated, message: failure.message),
      ),
      (user) => emit(AuthState.authenticated(user)),
    );
  }

  Future<void> _onGoogle(
    AuthGoogleRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading, message: null));
    final result = await _signInWithGoogle();
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: state.user == null
              ? AuthStatus.unauthenticated
              : AuthStatus.authenticated,
          message: failure.message,
        ),
      ),
      (user) => emit(AuthState.authenticated(user)),
    );
  }

  Future<void> _onSignOut(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _signOut();
    emit(const AuthState.unauthenticated());
  }

  Future<void> _onReset(
    AuthPasswordResetRequested event,
    Emitter<AuthState> emit,
  ) async {
    final result = await _sendPasswordReset(event.email);
    result.fold(
      (failure) => emit(state.copyWith(message: failure.message)),
      (_) => emit(state.copyWith(message: 'reset_sent')),
    );
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
