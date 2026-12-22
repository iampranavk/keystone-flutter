import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient;

class _MockGoTrueClient extends Mock implements GoTrueClient;

class _FakeAuthResponse extends Fake implements AuthResponse;

class _FakeUserResponse extends Fake implements UserResponse;

AuthorizationCredentialAppleID _credential({
  String? identityToken = 'apple-id-token',
  String? givenName,
  String? familyName,
}) => AuthorizationCredentialAppleID(
  userIdentifier: 'apple-user',
  givenName: givenName,
  familyName: familyName,
  authorizationCode: 'code',
  email: 'a@b.co',
  identityToken: identityToken,
  state: null,
);

void main() {
  late GoTrueClient auth;
  late StreamController<AuthState> authEvents;
  late AuthRepository repo;
  late Future<AuthorizationCredentialAppleID> Function() appleSheet;
  String? nonceSentToApple;

  setUpAll(() {
    registerFallbackValue(OAuthProvider.apple);
    registerFallbackValue(UserAttributes());
  });

  setUp(() {
    auth = _MockGoTrueClient();
    authEvents = StreamController<AuthState>.broadcast();
    when(() => auth.onAuthStateChange).thenAnswer((_) => authEvents.stream);
    when(
      () => auth.signInWithIdToken(
        provider: any(named: 'provider'),
        idToken: any(named: 'idToken'),
        nonce: any(named: 'nonce'),
      ),
    ).thenAnswer((_) async => _FakeAuthResponse());
    when(() => auth.updateUser(any()))
        .thenAnswer((_) async => _FakeUserResponse());

    final client = _MockSupabaseClient();
    when(() => client.auth).thenReturn(auth);

    nonceSentToApple = null;
    appleSheet = () async => _credential();
    repo = AuthRepository(
      client: client,
      authRedirectUrl: 'keystone-test://login-callback',
      requestAppleCredential: ({required nonce}) {
        nonceSentToApple = nonce;
        return appleSheet();
      },
    );
  });

  tearDown(() async {
    await repo.dispose();
    await authEvents.close();
  });

  group('AuthRepository.signInWithApple', () {
    test('exchanges the Apple ID token, with a hashed nonce', () async {
      await repo.signInWithApple();

      final rawNonce =
          verify(
                () => auth.signInWithIdToken(
                  provider: OAuthProvider.apple,
                  idToken: 'apple-id-token',
                  nonce: captureAny(named: 'nonce'),
                ),
              ).captured.single
              as String;
      // Apple gets the SHA-256 hash; Supabase gets the raw value.
      expect(
        nonceSentToApple,
        sha256.convert(utf8.encode(rawNonce)).toString(),
      );
    });

    test('saves the name Apple shares on the first sign-in', () async {
      appleSheet = () async =>
          _credential(givenName: 'Pranav', familyName: 'K');

      await repo.signInWithApple();

      final attributes =
          verify(() => auth.updateUser(captureAny())).captured.single
              as UserAttributes;
      expect(attributes.data, {'full_name': 'Pranav K'});
    });

    test('does not touch the name when Apple sends none', () async {
      await repo.signInWithApple();
      verifyNever(() => auth.updateUser(any()));
    });

    test('reports a closed sheet as cancelled', () async {
      appleSheet = () async =>
          throw const SignInWithAppleAuthorizationException(
            code: AuthorizationErrorCode.canceled,
            message: 'The user canceled the authorization attempt.',
          );

      await expectLater(
        repo.signInWithApple(),
        throwsA(const AuthFailure.cancelled()),
      );
      verifyNever(
        () => auth.signInWithIdToken(
          provider: any(named: 'provider'),
          idToken: any(named: 'idToken'),
          nonce: any(named: 'nonce'),
        ),
      );
    });

    test('fails when Apple returns no ID token', () async {
      appleSheet = () async => _credential(identityToken: null);

      await expectLater(
        repo.signInWithApple(),
        throwsA(const AuthFailure.unexpected()),
      );
    });
  });
}
