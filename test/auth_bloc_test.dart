import 'package:bloc_test/bloc_test.dart';
import 'package:ecommerce_app/core/error/failures.dart';
import 'package:ecommerce_app/core/utils/result.dart';
import 'package:ecommerce_app/features/auth/domain/entities/user_entity.dart';
import 'package:ecommerce_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:ecommerce_app/features/auth/domain/use_cases/auth_use_cases.dart';
import 'package:ecommerce_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late _MockAuthRepository repository;
  late AuthBloc bloc;

  const user = UserEntity(
    id: '1',
    email: 'ada@shopsphere.dev',
    displayName: 'Ada',
  );

  setUp(() {
    repository = _MockAuthRepository();
    when(() => repository.watchUser()).thenAnswer((_) => Stream.value(null));
    bloc = AuthBloc(
      signIn: SignIn(repository),
      signUp: SignUp(repository),
      signOut: SignOut(repository),
      watchAuth: WatchAuth(repository),
      signInWithGoogle: SignInWithGoogle(repository),
      sendPasswordReset: SendPasswordReset(repository),
    );
  });

  tearDown(() => bloc.close());

  blocTest<AuthBloc, AuthState>(
    'emits unauthenticated when session is empty',
    build: () => bloc,
    act: (bloc) => bloc.add(const AuthStarted()),
    expect: () => [const AuthState.unauthenticated()],
  );

  blocTest<AuthBloc, AuthState>(
    'emits authenticated on successful sign in',
    build: () {
      when(
        () => repository.signIn(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => const Success(user));
      return bloc;
    },
    act: (bloc) => bloc.add(
      const AuthSignInRequested(email: 'ada@shopsphere.dev', password: 'secret1'),
    ),
    expect: () => [
      isA<AuthState>().having((s) => s.status, 'status', AuthStatus.loading),
      AuthState.authenticated(user),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'emits error message on failed sign in',
    build: () {
      when(
        () => repository.signIn(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => const FailureResult(AuthFailure('nope')));
      return bloc;
    },
    act: (bloc) => bloc.add(
      const AuthSignInRequested(email: 'x@y.z', password: 'secret1'),
    ),
    expect: () => [
      isA<AuthState>().having((s) => s.status, 'status', AuthStatus.loading),
      const AuthState(status: AuthStatus.unauthenticated, message: 'nope'),
    ],
  );
}
