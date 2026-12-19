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

  Matcher failureWith(Object message) =>
      throwsA(isA<AuthFailure>().having((f) => f.message, 'message', message));

  Future<void> signIn() =>
      repo.signInWithEmail(email: 'a@b.co', password: 'secret');

  group('AuthRepository', () {
    test('maps AuthException to AuthFailure with its message', () async {
      stubSignIn(() => throw const AuthException('Invalid login credentials'));
      await expectLater(signIn(), failureWith('Invalid login credentials'));
    });

    test('fails with a timeout message instead of hanging', () async {
      stubSignIn(() => Completer<AuthResponse>().future);
      await expectLater(signIn(), failureWith(contains('timed out')));
    });

    test('maps unexpected errors to a generic failure', () async {
      stubSignIn(() => throw StateError('boom'));
      await expectLater(
        signIn(),
        failureWith('Something went wrong. Please try again.'),
      );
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
          emits(
            isA<AuthFailure>().having(
              (f) => f.message,
              'message',
              AuthRepository.invalidLinkMessage,
            ),
          ),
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
