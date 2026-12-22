import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/data/google_auth_client.dart';
import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient;

class _MockGoTrueClient extends Mock implements GoTrueClient;

class _MockGoogleAuthClient extends Mock implements GoogleAuthClient;

class _FakeAuthResponse extends Fake implements AuthResponse;

void main() {
  late GoTrueClient auth;
  late SupabaseClient client;
  late GoogleAuthClient google;
  late StreamController<AuthState> authEvents;
  late AuthRepository repo;

  setUpAll(() => registerFallbackValue(OAuthProvider.google));

  setUp(() {
    auth = _MockGoTrueClient();
    authEvents = StreamController<AuthState>.broadcast();
    when(() => auth.onAuthStateChange).thenAnswer((_) => authEvents.stream);
    when(
      () => auth.signInWithIdToken(
        provider: any(named: 'provider'),
        idToken: any(named: 'idToken'),
        accessToken: any(named: 'accessToken'),
      ),
    ).thenAnswer((_) async => _FakeAuthResponse());

    client = _MockSupabaseClient();
    when(() => client.auth).thenReturn(auth);

    google = _MockGoogleAuthClient();
    repo = AuthRepository(
      client: client,
      authRedirectUrl: 'keystone-test://login-callback',
      google: google,
    );
  });

  tearDown(() async {
    await repo.dispose();
    await authEvents.close();
  });

  group('AuthRepository.signInWithGoogle', () {
    test('exchanges the Google ID token and access token', () async {
      when(
        () => google.signIn(),
      ).thenAnswer((_) async => (idToken: 'google-id', accessToken: 'access'));

      await repo.signInWithGoogle();

      verify(
        () => auth.signInWithIdToken(
          provider: OAuthProvider.google,
          idToken: 'google-id',
          accessToken: 'access',
        ),
      ).called(1);
    });

    test('reports a closed account picker as cancelled', () async {
      when(() => google.signIn()).thenThrow(
        const GoogleSignInException(code: GoogleSignInExceptionCode.canceled),
      );

      await expectLater(
        repo.signInWithGoogle(),
        throwsA(const AuthFailure.cancelled()),
      );
      verifyNever(
        () => auth.signInWithIdToken(
          provider: any(named: 'provider'),
          idToken: any(named: 'idToken'),
          accessToken: any(named: 'accessToken'),
        ),
      );
    });

    test('reports other Google errors as unexpected', () async {
      when(() => google.signIn()).thenThrow(
        const GoogleSignInException(
          code: GoogleSignInExceptionCode.clientConfigurationError,
        ),
      );

      await expectLater(
        repo.signInWithGoogle(),
        throwsA(const AuthFailure.unexpected()),
      );
    });

    test('fails when Google sign-in is not configured', () async {
      final withoutGoogle = AuthRepository(
        client: client,
        authRedirectUrl: 'keystone-test://login-callback',
      );
      addTearDown(withoutGoogle.dispose);

      await expectLater(
        withoutGoogle.signInWithGoogle(),
        throwsA(const AuthFailure.unexpected()),
      );
    });
  });

  test('signing out also signs out of Google', () async {
    when(() => auth.signOut()).thenAnswer((_) async {});
    when(() => google.signOut()).thenAnswer((_) async {});

    await repo.signOut();

    verify(() => google.signOut()).called(1);
  });
}
