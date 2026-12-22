import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Tokens from Google's native sign-in, ready to hand to Supabase.
typedef GoogleTokens = ({String idToken, String? accessToken});

/// Thin wrapper around `google_sign_in`, so AuthRepository can be tested
/// without the platform plugin.
class GoogleAuthClient {
  new({required this._webClientId, this._iosClientId});

  static const _scopes = ['email', 'profile'];

  /// The Web client ID: Google puts it in the ID token's audience on
  /// Android, and Supabase checks it.
  final String _webClientId;

  /// The iOS client ID; only used on iOS.
  final String? _iosClientId;

  Future<void>? _initialization;

  GoogleSignIn get _google => GoogleSignIn.instance;

  /// Shows Google's account picker. Throws [GoogleSignInException], with
  /// code `canceled` when the user closes it.
  Future<GoogleTokens> signIn() async {
    // google_sign_in must be initialized exactly once.
    await (_initialization ??= _google.initialize(
      clientId: defaultTargetPlatform == TargetPlatform.iOS
          ? _iosClientId
          : null,
      serverClientId: _webClientId,
    ));

    final account = await _google.authenticate(scopeHint: _scopes);
    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw const GoogleSignInException(
        code: GoogleSignInExceptionCode.unknownError,
        description: 'Google returned no ID token.',
      );
    }

    final authorization =
        await account.authorizationClient.authorizationForScopes(_scopes) ??
        await account.authorizationClient.authorizeScopes(_scopes);
    return (idToken: idToken, accessToken: authorization.accessToken);
  }

  /// Forgets the chosen account, so the picker shows again next time.
  Future<void> signOut() async {
    if (_initialization == null) return;
    await _google.signOut();
  }
}
