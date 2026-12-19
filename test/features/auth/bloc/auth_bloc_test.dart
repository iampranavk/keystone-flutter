import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keystone_flutter/features/auth/auth_bloc/auth_bloc.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/data/models/app_user.dart';
import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

void main() {
  late AuthRepository repo;
  const user = AppUser(id: '123', email: 'test@keystone.dev');

  setUp(() => repo = _MockAuthRepository());

  group('AuthBloc', () {
    test('initial state is unknown', () {
      expect(AuthBloc(authRepository: repo).state, const AuthState.unknown());
    });

    blocTest<AuthBloc, AuthState>(
      'follows the user stream',
      setUp: () =>
          when(() => repo.user)
              .thenAnswer((_) => Stream.fromIterable([user, null])),
      build: () => AuthBloc(authRepository: repo),
      act: (bloc) => bloc.add(const AuthSubscriptionRequested()),
      expect: () => const [
        AuthState.authenticated(user),
        AuthState.unauthenticated(),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'calls signOut on AuthSignOutRequested',
      setUp: () => when(() => repo.signOut()).thenAnswer((_) async {}),
      build: () => AuthBloc(authRepository: repo),
      act: (bloc) => bloc.add(const AuthSignOutRequested()),
      verify: (_) => verify(() => repo.signOut()).called(1),
    );

    blocTest<AuthBloc, AuthState>(
      'reports an error when signOut fails',
      setUp: () =>
          when(() => repo.signOut())
              .thenThrow(const AuthFailure('Network error')),
      build: () => AuthBloc(authRepository: repo),
      act: (bloc) => bloc.add(const AuthSignOutRequested()),
      errors: () => [isA<AuthFailure>()],
    );
  });
}
