import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keystone_flutter/features/auth/bloc/auth_bloc.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/data/models/app_user.dart';
import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

void main() {
  late AuthRepository repo;
  const user = AppUser(id: '123', email: 'test@keystone.dev');

  setUp(() {
    repo = _MockAuthRepository();
    when(() => repo.passwordRecovery).thenAnswer((_) => const Stream.empty());
    when(() => repo.linkErrors).thenAnswer((_) => const Stream.empty());
  });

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
              .thenThrow(const AuthFailure.server('Network error')),
      build: () => AuthBloc(authRepository: repo),
      act: (bloc) => bloc.add(const AuthSignOutRequested()),
      errors: () => [isA<AuthFailure>()],
    );

    blocTest<AuthBloc, AuthState>(
      'surfaces a link error once, then clears it',
      setUp: () {
        when(() => repo.user).thenAnswer((_) => const Stream.empty());
        when(() => repo.linkErrors).thenAnswer(
          (_) => Stream.value(const AuthFailure.server('Link expired')),
        );
      },
      build: () => AuthBloc(authRepository: repo),
      act: (bloc) => bloc.add(const AuthSubscriptionRequested()),
      expect: () => [
        const AuthState.unknown().withLinkError(
          const AuthFailure.server('Link expired'),
        ),
        const AuthState.unknown(),
      ],
    );

    group('password recovery', () {
      late StreamController<AppUser?> users;
      late StreamController<AppUser> recoveries;

      setUp(() {
        users = StreamController<AppUser?>();
        recoveries = StreamController<AppUser>();
        when(() => repo.user).thenAnswer((_) => users.stream);
        when(() => repo.passwordRecovery).thenAnswer((_) => recoveries.stream);
      });

      tearDown(() {
        // close() on a never-listened controller never completes,
        // so don't await it.
        unawaited(users.close());
        unawaited(recoveries.close());
      });

      blocTest<AuthBloc, AuthState>(
        'enters recovery, stays there on session updates, '
        'and leaves once completed',
        build: () => AuthBloc(authRepository: repo),
        act: (bloc) async {
          bloc.add(const AuthSubscriptionRequested());
          await Future<void>.delayed(Duration.zero);
          recoveries.add(user);
          await Future<void>.delayed(Duration.zero);
          users.add(user); // e.g. a token refresh while on the reset screen
          await Future<void>.delayed(Duration.zero);
          bloc.add(const AuthPasswordRecoveryCompleted());
        },
        expect: () => const [
          AuthState.passwordRecovery(user),
          AuthState.authenticated(user),
        ],
      );

      blocTest<AuthBloc, AuthState>(
        'cancelling recovery (sign out) leads to unauthenticated',
        build: () => AuthBloc(authRepository: repo),
        act: (bloc) async {
          bloc.add(const AuthSubscriptionRequested());
          await Future<void>.delayed(Duration.zero);
          recoveries.add(user);
          await Future<void>.delayed(Duration.zero);
          users.add(null);
        },
        expect: () => const [
          AuthState.passwordRecovery(user),
          AuthState.unauthenticated(),
        ],
      );

      blocTest<AuthBloc, AuthState>(
        'ignores AuthPasswordRecoveryCompleted outside recovery',
        build: () => AuthBloc(authRepository: repo),
        seed: () => const AuthState.authenticated(user),
        act: (bloc) => bloc.add(const AuthPasswordRecoveryCompleted()),
        expect: () => const <AuthState>[],
      );
    });
  });
}
