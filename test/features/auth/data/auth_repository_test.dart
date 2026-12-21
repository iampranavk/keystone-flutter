import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient;

class _MockGoTrueClient extends Mock implements GoTrueClient;

void main() {
  late GoTrueClient auth;
  late StreamController<AuthState> authEvents;
  late AuthRepository repo;

  setUp(() {
    auth = _MockGoTrueClient();
    authEvents = StreamController<AuthState>.broadcast();
    when(() => auth.onAuthStateChange).thenAnswer((_) => authEvents.stream);
    final client = _MockSupabaseClient();
    when(() => client.auth).thenReturn(auth);
    repo = AuthRepository(
      client: client,
      authRedirectUrl: 'keystone-test://login-callback',
      timeout: const Duration(milliseconds: 50),
    );
  });

  tearDown(() async {
    await repo.dispose();
    await authEvents.close();
  });

  void stubSignIn(Future<AuthResponse> Function() answer) {
    when(
      () => auth.signInWithPassword(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) => answer());
  }

  Future<void> signIn() =>
      repo.signInWithEmail(email: 'a@b.co', password: 'secret');

  group('AuthRepository', () {
    test('maps AuthException to a server failure with its message', () async {
      stubSignIn(() => throw const AuthException('Invalid login credentials'));
      await expectLater(
        signIn(),
        throwsA(const AuthFailure.server('Invalid login credentials')),
      );
    });

    test('fails with a timeout instead of hanging', () async {
      stubSignIn(() => Completer<AuthResponse>().future);
      await expectLater(signIn(), throwsA(const AuthFailure.timeout()));
    });

    test('maps unexpected errors to a generic failure', () async {
      stubSignIn(() => throw StateError('boom'));
      await expectLater(signIn(), throwsA(const AuthFailure.unexpected()));
    });

    test('sends the magic link with the app deep link', () async {
      when(
        () => auth.signInWithOtp(
          email: any(named: 'email'),
          emailRedirectTo: any(named: 'emailRedirectTo'),
        ),
      ).thenAnswer((_) async {});

      await repo.sendMagicLink('a@b.co');

      verify(
        () => auth.signInWithOtp(
          email: 'a@b.co',
          emailRedirectTo: 'keystone-test://login-callback',
        ),
      ).called(1);
    });

    test('sends the reset email with the app deep link', () async {
      when(
        () => auth.resetPasswordForEmail(
          any(),
          redirectTo: any(named: 'redirectTo'),
        ),
      ).thenAnswer((_) async {});

      await repo.sendPasswordResetEmail('a@b.co');

      verify(
        () => auth.resetPasswordForEmail(
          'a@b.co',
          redirectTo: 'keystone-test://login-callback',
        ),
      ).called(1);
    });

    group('linkErrors', () {
      test('reports an invalid or expired link, even before anyone '
          'listens', () async {
        // Arrives before linkErrors is listened to, like a cold start.
        authEvents.addError(
          const AuthException('Email link is invalid or has expired'),
        );
        await expectLater(
          repo.linkErrors,
          emits(const AuthFailure.invalidLink()),
        );
      });

      test('ignores API and network errors on the auth stream', () async {
        authEvents.addError(const AuthApiException('Invalid Refresh Token'));
        await Future<void>.delayed(Duration.zero);
        await repo.dispose();
        await expectLater(repo.linkErrors, emitsDone);
      });
    });
  });
}
